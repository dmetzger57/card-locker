import CardLockerCore
import Foundation
import LocalAuthentication
import Security

struct KeychainError: LocalizedError {
    let status: OSStatus
    var errorDescription: String? {
        (SecCopyErrorMessageString(status, nil) as String?) ?? "Keychain error \(status)"
    }
}

/// The two Keychain items the app uses:
/// - `pepper`: 32 random bytes mixed into the PIN-derived key. Without it the files in
///   Documents/card-locker can't be attacked by guessing PINs offline.
/// - `master-key`: a copy of the master key that only Face ID (or Touch ID) can release.
///   Invalidated by the system when the enrolled faces/fingers change.
enum Keychain {
    static let service = "com.dmetzger57.cardlocker"
    private static let pepperAccount = "pepper"
    private static let masterKeyAccount = "master-key"

    private static func baseQuery(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    // MARK: Pepper

    /// The device pepper, created on first use when `create` is set.
    static func pepper(create: Bool) throws -> Data {
        var query = baseQuery(pepperAccount)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data { return data }
        guard status == errSecItemNotFound else { throw KeychainError(status: status) }
        guard create else { throw VaultError.missingDeviceKey }

        let pepper = Crypto.randomBytes(32)
        var add = baseQuery(pepperAccount)
        add[kSecValueData as String] = pepper
        // Not "ThisDeviceOnly": it moves to a new iPhone in an encrypted backup along with the files,
        // so restored cards still open with the PIN. Unencrypted backups carry no Keychain items.
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let addStatus = SecItemAdd(add as CFDictionary, nil)
        guard addStatus == errSecSuccess else { throw KeychainError(status: addStatus) }
        return pepper
    }

    static func deletePepper() {
        SecItemDelete(baseQuery(pepperAccount) as CFDictionary)
    }

    // MARK: Biometric master key

    static func saveBiometricMasterKey(_ key: Data) throws {
        deleteBiometricMasterKey()
        var error: Unmanaged<CFError>?
        guard let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
                                                           .biometryCurrentSet, &error) else {
            throw error!.takeRetainedValue() as Error
        }
        var add = baseQuery(masterKeyAccount)
        add[kSecValueData as String] = key
        add[kSecAttrAccessControl as String] = access
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    static func deleteBiometricMasterKey() {
        SecItemDelete(baseQuery(masterKeyAccount) as CFDictionary)
    }

    enum BiometricResult: Sendable {
        case key(Data)
        /// The item is gone: never saved, or invalidated because the enrolled biometrics changed.
        case unavailable
        case cancelled
        case failed(String)
    }

    /// Shows the Face ID prompt and returns the master key. Blocks: call off the main thread.
    static func loadBiometricMasterKey(reason: String) -> BiometricResult {
        let context = LAContext()
        context.localizedReason = reason
        context.localizedFallbackTitle = "Enter PIN"
        var query = baseQuery(masterKeyAccount)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecUseAuthenticationContext as String] = context
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
        case errSecSuccess:
            guard let data = result as? Data else { return .failed("No key data") }
            return .key(data)
        case errSecItemNotFound: return .unavailable
        case errSecUserCanceled, errSecInteractionNotAllowed: return .cancelled
        default: return .failed(KeychainError(status: status).localizedDescription)
        }
    }
}

/// What the device offers: Face ID, Touch ID or Optic ID.
enum Biometrics {
    static var isAvailable: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    private static var type: LABiometryType {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return context.biometryType
    }

    static var name: String {
        switch type {
        case .touchID: "Touch ID"
        case .opticID: "Optic ID"
        default: "Face ID"
        }
    }

    static var symbol: String {
        switch type {
        case .touchID: "touchid"
        case .opticID: "opticid"
        default: "faceid"
        }
    }
}
