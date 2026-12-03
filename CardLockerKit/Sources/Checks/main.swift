// Self-checks for CardLockerCore: `make checks` (or `swift run Checks` in CardLockerKit).
import CardLockerCore
import CryptoKit
import Foundation

var failures = 0
var passed = 0

@MainActor func check(_ condition: @autoclosure () throws -> Bool, _ message: String, line: Int = #line) {
    do {
        if try condition() { passed += 1; return }
        print("FAIL (line \(line)): \(message)")
    } catch {
        print("FAIL (line \(line)): \(message) threw \(error)")
    }
    failures += 1
}

@MainActor func expectError(_ expected: VaultError, _ message: String, line: Int = #line, _ body: () throws -> Void) {
    do {
        try body()
        print("FAIL (line \(line)): \(message): no error")
        failures += 1
    } catch let error as VaultError where error == expected {
        passed += 1
    } catch {
        print("FAIL (line \(line)): \(message): got \(error), expected \(expected)")
        failures += 1
    }
}

let tmp = FileManager.default.temporaryDirectory.appending(path: "card-locker-checks-\(UUID().uuidString)")
defer { try? FileManager.default.removeItem(at: tmp) }
let pepper = Crypto.randomBytes(32)

// MARK: Crypto
do {
    let key = SymmetricKey(size: .bits256)
    let sealed = try Crypto.seal(Data("hello".utf8), using: key)
    check(try Crypto.open(sealed, using: key) == Data("hello".utf8), "seal/open round trip")
    check((try? Crypto.open(sealed, using: SymmetricKey(size: .bits256))) == nil, "open with another key fails")
    var tampered = sealed
    tampered[tampered.count - 1] ^= 0x01
    check((try? Crypto.open(tampered, using: key)) == nil, "tampered data fails to open")
    // RFC 7914 §11 PBKDF2-HMAC-SHA256 test vector
    let vector = try Crypto.pbkdf2SHA256("passwd", salt: Data("salt".utf8), iterations: 1, length: 64)
    check(vector.map { String(format: "%02x", $0) }.joined().hasPrefix("55ac046e56e3089fec1691c22544b605"), "PBKDF2 test vector")
} catch { print("FAIL: crypto threw \(error)"); failures += 1 }

// MARK: Vault
do {
    let vault = Vault(root: tmp.appending(path: "vault"), iterations: 1_000)
    check(!vault.isSetUp, "new vault is not set up")
    check(!Vault.isValidPin("12345") && !Vault.isValidPin("12345a") && !Vault.isValidPin("１２３４５６") && Vault.isValidPin("012345"), "PIN validation")
    expectError(.invalidPin, "create with a short PIN") { _ = try vault.create(pin: "123", pepper: pepper) }
    let key = try vault.create(pin: "246810", pepper: pepper)
    check(vault.isSetUp, "vault is set up after create")
    expectError(.alreadySetUp, "create twice") { _ = try vault.create(pin: "246810", pepper: pepper) }
    check(try vault.unlock(pin: "246810", pepper: pepper).data == key.data, "unlock with the PIN returns the master key")
    check(vault.verify(key) && !vault.verify(SymmetricKey(size: .bits256)), "verify accepts only the master key")
    expectError(.wrongPin, "unlock with the right PIN but another device's pepper") {
        _ = try vault.unlock(pin: "246810", pepper: Crypto.randomBytes(32))
    }
    let headerText = try String(contentsOf: vault.headerURL, encoding: .utf8)
    check(!headerText.contains("246810"), "the PIN is not stored")

    // lockout: attempts 1...4 counted above (1 so far) -> wrong PINs up to the 5th free attempt, then delays
    let t0 = Date()
    for _ in 2..<Vault.freeAttempts {
        expectError(.wrongPin, "wrong PIN") { _ = try vault.unlock(pin: "000000", pepper: pepper, now: t0) }
    }
    expectError(.lockedOut(until: t0.addingTimeInterval(30)), "5th wrong PIN locks for 30s") {
        _ = try vault.unlock(pin: "000000", pepper: pepper, now: t0)
    }
    expectError(.lockedOut(until: t0.addingTimeInterval(30)), "even the right PIN is refused while locked out") {
        _ = try vault.unlock(pin: "246810", pepper: pepper, now: t0.addingTimeInterval(10))
    }
    let t1 = t0.addingTimeInterval(31)
    expectError(.lockedOut(until: t1.addingTimeInterval(60)), "6th wrong PIN locks for 60s") {
        _ = try vault.unlock(pin: "000000", pepper: pepper, now: t1)
    }
    check(try vault.unlock(pin: "246810", pepper: pepper, now: t1.addingTimeInterval(61)).data == key.data, "right PIN after the delay")
    check(try vault.readHeader().failedAttempts == 0 && vault.readHeader().lockedUntil == nil, "success resets the counter")
    check(Vault.lockoutDelay(afterFailures: 50) == 3600, "delay caps at an hour")

    try vault.changePin(from: "246810", to: "135790", pepper: pepper)
    check(try vault.unlock(pin: "135790", pepper: pepper).data == key.data, "new PIN unlocks the same master key")
    expectError(.wrongPin, "old PIN no longer works") { _ = try vault.unlock(pin: "246810", pepper: pepper) }
    _ = try vault.unlock(pin: "135790", pepper: pepper)

    // MARK: Encrypted store
    let store = EncryptedStore(root: vault.root, key: key)
    check(try store.loadLibrary() == Library(), "empty library before the first save")
    var library = Library()
    let card = Card(title: "Secret Visa Platinum", text: "4111 1111 1111 1111\nexp 12/30", keywords: ["Credit", " travel  cards "])
    library.upsert(card)
    try store.save(library)
    try store.writeImage(Data("JPEG-FRONT-BYTES".utf8), card: card.id, side: .front)
    check(try store.loadLibrary() == library, "library round trip")
    check(try store.readImage(card: card.id, side: .front) == Data("JPEG-FRONT-BYTES".utf8), "image round trip")
    check(try store.readImage(card: card.id, side: .back) == nil, "a missing side reads as nil")
    for url in [store.libraryURL, store.imageURL(card: card.id, side: .front)] {
        let raw = try Data(contentsOf: url)
        check(raw.range(of: Data("Secret Visa".utf8)) == nil && raw.range(of: Data("4111".utf8)) == nil
              && raw.range(of: Data("JPEG-FRONT".utf8)) == nil, "\(url.lastPathComponent) is not plaintext")
    }
    check((try? EncryptedStore(root: vault.root, key: SymmetricKey(size: .bits256)).loadLibrary()) == nil, "wrong key can't read the library")
    try store.deleteImage(card: card.id, side: .front)
    try store.deleteImage(card: card.id, side: .back) // missing: no error
    check(try store.readImage(card: card.id, side: .front) == nil, "image deleted")

    try vault.eraseAll()
    check(!vault.isSetUp && !FileManager.default.fileExists(atPath: vault.root.path), "erase removes everything")
} catch { print("FAIL: vault/store threw \(error)"); failures += 1 }

// MARK: Keywords and filtering
do {
    var lib = Library()
    let a = Card(title: "Visa", keywords: ["credit", "Travel"])
    let b = Card(title: "Aetna", keywords: ["insurance", "health"])
    let c = Card(title: "Costco", keywords: ["shopping", "credit"])
    let v = Card(title: "Wi-Fi", isVirtual: true, text: "SSID home\npw hunter2")
    for card in [a, b, c, v] { lib.upsert(card) }
    check(lib.cards.map(\.title) == ["Wi-Fi", "Costco", "Aetna", "Visa"], "new cards go on top")
    check(lib.keywords == ["credit", "health", "insurance", "shopping", "Travel"], "keywords collected and sorted ignoring case")
    check(lib.addKeyword("  CREDIT ") == "credit" && lib.keywords.count == 5, "adding an existing keyword (any case) returns it")
    check(lib.addKeyword("   ") == nil, "blank keyword rejected")
    check(lib.addKeyword("Loyalty   program") == "Loyalty program", "keyword whitespace normalized")

    check(Set(lib.filtered(by: []).map(\.title)) == ["Visa", "Aetna", "Costco", "Wi-Fi"], "no filter shows all")
    check(Set(lib.filtered(by: ["credit"]).map(\.title)) == ["Visa", "Costco"], "filter by one keyword")
    check(Set(lib.filtered(by: ["Travel", "health"]).map(\.title)) == ["Visa", "Aetna"], "filter any")
    check(lib.filtered(by: ["credit", "Travel"], matchAll: true).map(\.title) == ["Visa"], "filter all")

    check(lib.renameKeyword("Travel", to: "travel rewards") == "travel rewards", "rename")
    check(lib.card(id: a.id)?.keywords == ["credit", "travel rewards"] && !lib.keywords.contains("Travel"), "rename updates cards")
    check(lib.renameKeyword("shopping", to: "CREDIT") == "credit", "rename onto an existing keyword merges")
    check(lib.card(id: c.id)?.keywords == ["credit"] && !lib.keywords.contains("shopping"), "merge leaves no duplicate")
    check(lib.usageCount(of: "credit") == 2, "usage count")
    check(lib.renameKeyword("nope", to: "x") == nil && lib.renameKeyword("credit", to: " ") == nil, "rename rejects unknown/blank")
    lib.deleteKeyword("credit")
    check(!lib.keywords.contains("credit") && lib.cards.allSatisfy { !$0.keywords.contains("credit") }, "delete removes from all cards")

    var edited = lib.card(id: b.id)!
    edited.title = "Aetna PPO"
    lib.upsert(edited)
    check(lib.cards.count == 4 && lib.cards[2].title == "Aetna PPO", "upsert replaces in place")
    lib.moveCards(fromOffsets: [0], toOffset: 4)
    check(lib.cards.map(\.title) == ["Costco", "Aetna PPO", "Visa", "Wi-Fi"], "move card to the end")
    lib.removeCard(id: v.id)
    check(lib.cards.count == 3, "remove card")
}

print(failures == 0 ? "All \(passed) checks passed." : "\(failures) failed, \(passed) passed.")
exit(failures == 0 ? 0 : 1)
