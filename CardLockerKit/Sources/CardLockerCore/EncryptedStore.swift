import CryptoKit
import Foundation

enum FileStore {
    /// Writes atomically; on iOS the file is also only readable while the device is unlocked.
    static func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: .atomic)
        #endif
    }
}

/// The card data on disk, every file sealed with the master key:
///
///     card-locker/
///       vault.json                 wrapped master key (see Vault)
///       library.enc                cards + keywords (JSON)
///       images/<card id>-front.enc JPEG
///       images/<card id>-back.enc  JPEG
public struct EncryptedStore: Sendable {
    public let root: URL
    private let key: SymmetricKey

    public init(root: URL, key: SymmetricKey) {
        self.root = root
        self.key = key
    }

    public var libraryURL: URL { root.appending(path: "library.enc") }
    public var imagesURL: URL { root.appending(path: "images", directoryHint: .isDirectory) }

    public func imageURL(card: UUID, side: CardSide) -> URL {
        imagesURL.appending(path: "\(card.uuidString)-\(side.rawValue).enc")
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    private func seal(_ data: Data, to url: URL) throws {
        try FileStore.write(Crypto.seal(data, using: key), to: url)
    }

    private func open(_ url: URL) throws -> Data {
        try Crypto.open(Data(contentsOf: url), using: key)
    }

    public func loadLibrary() throws -> Library {
        guard exists(libraryURL) else { return Library() }
        let decoder = JSONDecoder()
        return try decoder.decode(Library.self, from: open(libraryURL))
    }

    public func save(_ library: Library) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        try seal(encoder.encode(library), to: libraryURL)
    }

    public func writeImage(_ data: Data, card: UUID, side: CardSide) throws {
        try seal(data, to: imageURL(card: card, side: side))
    }

    public func readImage(card: UUID, side: CardSide) throws -> Data? {
        let url = imageURL(card: card, side: side)
        return exists(url) ? try open(url) : nil
    }

    public func deleteImage(card: UUID, side: CardSide) throws {
        let url = imageURL(card: card, side: side)
        if exists(url) { try FileManager.default.removeItem(at: url) }
    }
}
