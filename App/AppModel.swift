import CardLockerCore
import CryptoKit
import Foundation
import Observation

/// Lock state. While unlocked it holds the master key and the open `CardStore`; locking drops both.
@MainActor @Observable
final class AppModel {
    enum Phase { case setup, locked, unlocked }

    static let dataFolder = URL.documentsDirectory.appending(path: "card-locker", directoryHint: .isDirectory)
    private static let biometricsDefaultsKey = "biometricsEnabled"

    private(set) var phase: Phase
    private(set) var store: CardStore?
    private(set) var isAuthenticating = false
    /// Shown on the lock screen (e.g. "Face ID changed").
    var lockMessage: String?
    /// Set after first setup so the wallet can offer to turn on Face ID.
    var offerBiometrics = false
    private(set) var biometricsEnabled: Bool

    let vault = Vault(root: AppModel.dataFolder)
    @ObservationIgnored private var masterKey: SymmetricKey?
    /// Face ID is tried by itself once per lock, not again after the user cancels it.
    @ObservationIgnored private var autoBiometricPending = true

    init() {
        phase = vault.isSetUp ? .locked : .setup
        biometricsEnabled = UserDefaults.standard.bool(forKey: Self.biometricsDefaultsKey) && vault.isSetUp
    }

    var biometricsAvailable: Bool { Biometrics.isAvailable }

    // MARK: Setup / unlock

    func setUp(pin: String) async throws {
        let vault = vault
        let pepper = try Keychain.pepper(create: true)
        let key = try await Task.detached { try vault.create(pin: pin, pepper: pepper) }.value
        try open(with: key)
        offerBiometrics = biometricsAvailable
        #if DEBUG
        seedDemoCardsIfRequested()
        #endif
    }

    func unlock(pin: String) async throws {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }
        let vault = vault
        let pepper = try Keychain.pepper(create: false)
        let key = try await Task.detached { try vault.unlock(pin: pin, pepper: pepper) }.value
        try open(with: key)
    }

    func unlockWithBiometrics() async {
        guard biometricsEnabled, phase == .locked, !isAuthenticating else { return }
        isAuthenticating = true
        defer { isAuthenticating = false }
        let reason = "Unlock your cards"
        let result = await Task.detached { Keychain.loadBiometricMasterKey(reason: reason) }.value
        switch result {
        case .key(let data):
            let key = SymmetricKey(data: data)
            guard vault.verify(key) else {
                disableBiometrics(message: "\(Biometrics.name) needs to be turned on again in Settings. Enter your PIN.")
                return
            }
            do { try open(with: key) } catch { lockMessage = error.localizedDescription }
        case .unavailable:
            disableBiometrics(message: "\(Biometrics.name) settings changed. Enter your PIN, then turn \(Biometrics.name) on again in Settings.")
        case .cancelled:
            break
        case .failed(let message):
            lockMessage = message
        }
    }

    /// Called when the app becomes active and when the lock screen appears.
    func autoBiometricIfNeeded() async {
        guard autoBiometricPending, phase == .locked, biometricsEnabled else { return }
        autoBiometricPending = false
        await unlockWithBiometrics()
    }

    private func open(with key: SymmetricKey) throws {
        store = try CardStore(storage: EncryptedStore(root: Self.dataFolder, key: key))
        masterKey = key
        lockMessage = nil
        phase = .unlocked
    }

    func lock() {
        guard phase == .unlocked else { return }
        store = nil
        masterKey = nil
        offerBiometrics = false
        autoBiometricPending = true
        phase = .locked
    }

    // MARK: Settings

    func setBiometrics(enabled: Bool) throws {
        if enabled {
            guard let masterKey else { return }
            try Keychain.saveBiometricMasterKey(masterKey.data)
        } else {
            Keychain.deleteBiometricMasterKey()
        }
        biometricsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.biometricsDefaultsKey)
    }

    private func disableBiometrics(message: String) {
        try? setBiometrics(enabled: false)
        lockMessage = message
    }

    /// Checks the PIN without changing anything except the wrong-attempt counter.
    func verify(pin: String) async throws {
        let vault = vault
        let pepper = try Keychain.pepper(create: false)
        _ = try await Task.detached { try vault.unlock(pin: pin, pepper: pepper) }.value
    }

    func changePin(from old: String, to new: String) async throws {
        let vault = vault
        let pepper = try Keychain.pepper(create: false)
        try await Task.detached { try vault.changePin(from: old, to: new, pepper: pepper) }.value
    }

    /// Deletes every card and the PIN, back to first-run setup.
    func eraseEverything() throws {
        try vault.eraseAll()
        Keychain.deleteBiometricMasterKey()
        Keychain.deletePepper()
        UserDefaults.standard.set(false, forKey: Self.biometricsDefaultsKey)
        biometricsEnabled = false
        store = nil
        masterKey = nil
        lockMessage = nil
        phase = .setup
    }
}
