import CryptoKit
import Foundation

/// `vault.json`: the master key, wrapped with a key derived from the PIN, plus the failed-attempt state.
/// The PIN itself is never stored.
public struct VaultHeader: Codable, Equatable, Sendable {
    public var version = 1
    public var kdf = "pbkdf2-sha256+hkdf-sha256"
    public var iterations: Int
    public var salt: Data
    /// The master key sealed with the key-encryption key (AES-256-GCM).
    public var wrappedKey: Data
    /// A known value sealed with the master key, to check a key obtained another way (Face ID).
    public var keyCheck: Data
    public var failedAttempts = 0
    public var lockedUntil: Date?
}

public enum VaultError: Error, Equatable, LocalizedError {
    case notSetUp
    case alreadySetUp
    case invalidPin
    case wrongPin
    case lockedOut(until: Date)
    case missingDeviceKey

    public var errorDescription: String? {
        switch self {
        case .notSetUp: "Card Locker has not been set up."
        case .alreadySetUp: "Card Locker is already set up."
        case .invalidPin: "The PIN must be 6 digits."
        case .wrongPin: "Wrong PIN."
        case .lockedOut: "Too many wrong PINs."
        case .missingDeviceKey: "This device's Card Locker key is missing from the Keychain, so the cards can't be decrypted."
        }
    }
}

/// Creates, unlocks and re-keys the vault in `root`. Unlocking returns the master key that encrypts
/// every other file (see `EncryptedStore`).
///
/// The slow operations (PBKDF2) block: call them off the main thread.
public struct Vault: Sendable {
    public static let pinLength = 6
    /// OWASP's recommendation for PBKDF2-HMAC-SHA256.
    public static let defaultIterations = 600_000
    /// Wrong PINs allowed before each further one adds a delay.
    public static let freeAttempts = 5
    static let checkPlaintext = Data("card-locker key check".utf8)

    public let root: URL
    public let iterations: Int

    public init(root: URL, iterations: Int = Vault.defaultIterations) {
        self.root = root
        self.iterations = iterations
    }

    public var headerURL: URL { root.appending(path: "vault.json") }

    public var isSetUp: Bool { FileManager.default.fileExists(atPath: headerURL.path(percentEncoded: false)) }

    public static func isValidPin(_ pin: String) -> Bool {
        pin.count == pinLength && pin.allSatisfy { $0.isASCII && $0.isNumber }
    }

    /// The delay imposed after `failures` consecutive wrong PINs.
    public static func lockoutDelay(afterFailures failures: Int) -> TimeInterval {
        guard failures >= freeAttempts else { return 0 }
        let steps: [TimeInterval] = [30, 60, 5 * 60, 15 * 60, 60 * 60]
        return steps[min(failures - freeAttempts, steps.count - 1)]
    }

    public func readHeader() throws -> VaultHeader {
        guard isSetUp else { throw VaultError.notSetUp }
        let decoder = JSONDecoder()
        return try decoder.decode(VaultHeader.self, from: Data(contentsOf: headerURL))
    }

    func writeHeader(_ header: VaultHeader) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileStore.write(encoder.encode(header), to: headerURL)
    }

    /// Creates a new vault with a fresh random master key and returns that key.
    public func create(pin: String, pepper: Data) throws -> SymmetricKey {
        guard Self.isValidPin(pin) else { throw VaultError.invalidPin }
        guard !isSetUp else { throw VaultError.alreadySetUp }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let master = SymmetricKey(size: .bits256)
        try writeHeader(wrap(master, pin: pin, pepper: pepper))
        return master
    }

    private func wrap(_ master: SymmetricKey, pin: String, pepper: Data) throws -> VaultHeader {
        let salt = Crypto.randomBytes(16)
        let kek = try Crypto.keyEncryptionKey(pin: pin, salt: salt, pepper: pepper, iterations: iterations)
        return VaultHeader(iterations: iterations, salt: salt,
                           wrappedKey: try Crypto.seal(master.data, using: kek),
                           keyCheck: try Crypto.seal(Self.checkPlaintext, using: master))
    }

    /// Returns the master key for a correct PIN. A wrong PIN is counted, and past `freeAttempts`
    /// each one locks the vault for a growing delay (`VaultError.lockedOut`).
    public func unlock(pin: String, pepper: Data, now: Date = Date()) throws -> SymmetricKey {
        var header = try readHeader()
        if let until = header.lockedUntil, until > now { throw VaultError.lockedOut(until: until) }
        let kek = try Crypto.keyEncryptionKey(pin: pin, salt: header.salt, pepper: pepper, iterations: header.iterations)
        if let raw = try? Crypto.open(header.wrappedKey, using: kek) {
            if header.failedAttempts != 0 || header.lockedUntil != nil {
                header.failedAttempts = 0
                header.lockedUntil = nil
                try writeHeader(header)
            }
            return SymmetricKey(data: raw)
        }
        header.failedAttempts += 1
        let delay = Self.lockoutDelay(afterFailures: header.failedAttempts)
        header.lockedUntil = delay > 0 ? now.addingTimeInterval(delay) : nil
        try writeHeader(header)
        if let until = header.lockedUntil { throw VaultError.lockedOut(until: until) }
        throw VaultError.wrongPin
    }

    /// Whether `key` is this vault's master key (used for a key that came back from Face ID).
    public func verify(_ key: SymmetricKey) -> Bool {
        guard let header = try? readHeader(), let plain = try? Crypto.open(header.keyCheck, using: key) else { return false }
        return plain == Self.checkPlaintext
    }

    /// Re-wraps the master key under a new PIN. The data files don't change.
    public func changePin(from old: String, to new: String, pepper: Data) throws {
        guard Self.isValidPin(new) else { throw VaultError.invalidPin }
        let master = try unlock(pin: old, pepper: pepper)
        try writeHeader(wrap(master, pin: new, pepper: pepper))
    }

    /// Deletes the vault and every card in it.
    public func eraseAll() throws {
        if FileManager.default.fileExists(atPath: root.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: root)
        }
    }
}
