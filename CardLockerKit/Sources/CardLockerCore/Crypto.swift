import CommonCrypto
import CryptoKit
import Foundation

public enum CryptoError: Error {
    case sealFailed
    case keyDerivationFailed
}

/// The primitives everything else is built on: AES-256-GCM for data, PBKDF2-SHA256 + HKDF for
/// turning a PIN into a key-encryption key.
public enum Crypto {
    public static func randomBytes(_ count: Int) -> Data {
        SymmetricKey(size: SymmetricKeySize(bitCount: count * 8)).data
    }

    /// AES-256-GCM. Output is nonce ‖ ciphertext ‖ tag; any change to it makes `open` fail.
    public static func seal(_ plaintext: Data, using key: SymmetricKey) throws -> Data {
        guard let combined = try AES.GCM.seal(plaintext, using: key).combined else { throw CryptoError.sealFailed }
        return combined
    }

    public static func open(_ sealed: Data, using key: SymmetricKey) throws -> Data {
        try AES.GCM.open(AES.GCM.SealedBox(combined: sealed), using: key)
    }

    public static func pbkdf2SHA256(_ password: String, salt: Data, iterations: Int, length: Int = 32) throws -> Data {
        let password = Array(password.utf8CString.dropLast()) // without the trailing NUL
        var derived = [UInt8](repeating: 0, count: length)
        let status = salt.withUnsafeBytes { saltBytes in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), password, password.count,
                                 saltBytes.bindMemory(to: UInt8.self).baseAddress, salt.count,
                                 CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(iterations),
                                 &derived, length)
        }
        guard status == kCCSuccess else { throw CryptoError.keyDerivationFailed }
        return Data(derived)
    }

    /// The key that wraps the master key: PBKDF2 over the PIN (slow, salted), then HKDF with the
    /// device "pepper" from the Keychain, so the files alone are not enough to guess the PIN offline.
    public static func keyEncryptionKey(pin: String, salt: Data, pepper: Data, iterations: Int) throws -> SymmetricKey {
        let stretched = try pbkdf2SHA256(pin, salt: salt, iterations: iterations)
        return HKDF<SHA256>.deriveKey(inputKeyMaterial: SymmetricKey(data: stretched), salt: pepper,
                                      info: Data("card-locker kek v1".utf8), outputByteCount: 32)
    }
}

extension SymmetricKey {
    public var data: Data { withUnsafeBytes { Data($0) } }
}
