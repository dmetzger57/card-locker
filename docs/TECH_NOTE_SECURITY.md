# Cardlatch Tech Note: Security and Privacy

Version 1.0.0 (build 5) · December 2026

Cardlatch 1.0.0 keeps every card, picture and keyword encrypted at rest with AES-256-GCM under a random 256-bit master key, and the app has no network code: no data leaves the iPhone except inside the user's own device backups. The master key is stored only in wrapped form, recoverable with the user's 6-digit PIN (PBKDF2-HMAC-SHA256, 600,000 iterations, then HKDF with a 32-byte device secret from the Keychain) or with Face ID through a biometry-bound Keychain item.

This note describes the design as implemented in version 1.0.0 (build 5), with parameters taken from the source code. It is written for testers, reviewers and anyone deciding whether to trust the app with sensitive cards. Its earlier name, card-locker, remains in the source repository, the data folder and some internal identifiers, so that existing cards keep working.

## Threat model

Cardlatch is built to keep cards private from someone who gets hold of the phone, its files or a backup, and from casual exposure while the app is in use. It does not defend against someone who knows the PIN or controls the unlocked phone.

| Threat | Protected | How, or why not |
| --- | --- | --- |
| Lost or stolen iPhone, locked | Yes | Files use iOS Complete data protection, so they are unreadable while the phone is locked, on top of the app's own encryption. |
| App files copied off the device without the Keychain (unencrypted Finder backup, forensic file copy) | Yes | Every file is AES-256-GCM under the master key. Guessing the PIN also needs the 32-byte Keychain pepper, which these copies don't contain. |
| Someone picks up the unlocked phone after the app was used | Yes | The app discards the master key and decrypted cards as soon as it goes to the background. |
| Card contents visible in the app switcher | Yes | A cover view hides the cards whenever the app is not active. |
| Copied text reaching other devices or lingering | Yes | Copies are local-only (no Universal Clipboard) and expire after 120 seconds. |
| Guessing the PIN on the device | Slowed | 5 free attempts, then 30 s, 1 min, 5 min, 15 min, then 1 h per wrong PIN. See *Limitations* on the device clock. |
| Altered or swapped files | Detected | GCM authentication fails, so the file does not open. |
| Someone who knows or watches you enter the PIN | No | The PIN is the key. |
| Malware, a jailbroken phone, or an attacker in control of the unlocked phone | No | Out of scope for an app; relies on iOS integrity. |
| Screenshots or screen recording while a card is open | No | The app does not block or detect them. |
| Encrypted backup plus its password (or the iCloud account) | Partly | That backup carries the pepper, leaving only the PIN. A 6-digit PIN has 1,000,000 values, which dedicated hardware can search offline despite 600,000 PBKDF2 iterations. |
| Being made to look at the phone (Face ID under coercion) | No | Turn Face ID off in Settings if this is a concern. |

## Key hierarchy

One random master key encrypts all card data, and it exists on the device only in two protected forms: wrapped by a key derived from the PIN, and as a Face ID–gated Keychain item.

![Key hierarchy: the PIN path and the Face ID path both lead to the master key, which encrypts the card files](tech-note-key-hierarchy.svg)

The PIN path needs both the PIN and the pepper from the Keychain; the Face ID path needs a biometric match on this iPhone. Either yields the same master key, which never touches disk unwrapped.

## Cryptography

All primitives come from Apple's CryptoKit and CommonCrypto; the app implements no cryptography of its own. Parameters below are from `Crypto.swift` and `Vault.swift`.

| Purpose | Algorithm | Parameters |
| --- | --- | --- |
| Master key | Random, `SymmetricKey(size: .bits256)` | 256 bits, generated once at setup |
| Data encryption | AES-256-GCM (CryptoKit) | Fresh random 96-bit nonce per write; stored as nonce ‖ ciphertext ‖ 128-bit tag |
| PIN stretching | PBKDF2-HMAC-SHA256 (CommonCrypto) | 600,000 iterations (OWASP's recommendation), 16-byte random salt, 32-byte output |
| Key-encryption key | HKDF-SHA256 (CryptoKit) | Input: PBKDF2 output. Salt: 32-byte Keychain pepper. Info: `card-locker kek v1`. Output: 32 bytes |
| Master key wrapping | AES-256-GCM under the key-encryption key | Wrapped key stored in `vault.json` |
| Face ID key check | AES-256-GCM of a fixed string under the master key | Confirms a key released by Face ID is the right one |
| Pepper | Random | 32 bytes, Keychain, created at setup |

A new salt is drawn whenever the PIN is set or changed. Changing the PIN re-wraps the same master key, so card files are not re-encrypted. Erasing deletes the data folder and the Keychain items, which destroys the key.

## Storage and file protection

Everything the app keeps is in one folder in its sandbox, `Documents/card-locker`, and every file except the vault header is a single AES-256-GCM box under the master key. Files are written atomically with iOS `completeFileProtection`, so they are readable only while the phone is unlocked.

| Path | Contents | Protection |
| --- | --- | --- |
| `vault.json` | Format version, KDF name, iterations, salt, wrapped master key, key check, failed-attempt count, lockout time | Plain JSON; holds no PIN and no usable key. Complete data protection |
| `library.enc` | All cards (name, type, text, colour, keywords, timestamps) and the keyword list, as JSON | AES-256-GCM, Complete data protection |
| `images/<card id>-front.enc`, `-back.enc` | Card pictures as JPEG | AES-256-GCM, Complete data protection |

| Keychain item | Contents | Accessibility | In backups |
| --- | --- | --- | --- |
| `pepper` | 32 random bytes mixed into the PIN-derived key | After first unlock | Encrypted backups only |
| `master-key` | Copy of the master key for Face ID | When passcode set, this device only, `biometryCurrentSet` | Never |

**Pictures.** Imported and scanned images are downscaled to at most 2,048 pixels and re-encoded as JPEG (quality 0.85) before encryption, which drops the original file's metadata such as location. Photos are picked with the system photo picker, so the app has no access to the rest of the photo library.

**Memory.** Decrypted cards and a picture cache live in memory only while the app is unlocked. Locking releases the store and the master key. Nothing decrypted is written to disk.

**Settings.** `UserDefaults` holds only whether Face ID unlock is on.

## Unlocking, lockout and in-app protections

The app holds the master key only between a successful unlock and the next time it leaves the screen.

**PIN unlock.** The PIN must be exactly 6 ASCII digits. The app derives the key-encryption key and tries to open the wrapped master key; GCM authentication failing is what identifies a wrong PIN, so no PIN hash or verifier is stored. PBKDF2 runs off the main thread.

**Wrong PINs.** The count and the end of any lockout are saved in `vault.json`, so they survive force-quitting and relaunching. A correct PIN resets them.

| Consecutive wrong PINs | Wait before the next try |
| --- | --- |
| 1 to 4 | None |
| 5 | 30 seconds |
| 6 | 1 minute |
| 7 | 5 minutes |
| 8 | 15 minutes |
| 9 and more | 1 hour each |

**Face ID.** Turning Face ID on stores a copy of the master key in a Keychain item bound to the currently enrolled biometrics. iOS releases it only after a successful match; adding or removing a face deletes it, and the app falls back to the PIN. A key released this way is checked against the vault's key-check value before use. Touch ID and Optic ID work the same way on devices that have them.

**Locking.** When the app moves to the background it drops the decrypted store and the master key and returns to the lock screen. *Lock Now* in Settings does the same on demand.

**App switcher.** Whenever the app is not active, including when the app switcher or a system prompt is showing, a cover view replaces the cards, so the snapshot iOS takes shows no card content.

**Clipboard.** *Copy* on a virtual card writes to the clipboard with the local-only option (no Universal Clipboard) and a 120-second expiration. Text copied from a card picture gets the same treatment. The picture's text is recognized on the device by Apple's VisionKit and is not stored. *Copy* in the iOS selection menu first makes an ordinary copy, which the app immediately replaces with a local-only, expiring one. Other items in that menu, such as *Look Up*, are iOS features that may send the selected text to Apple when tapped.

## Privacy

Cardlatch collects nothing: there is no account, no analytics, no advertising and no networking code in the app, so card data has no path off the device other than the user's own backups.

- **No network use.** The source contains no networking APIs; the app works the same in Airplane Mode.
- **Privacy manifest** (`PrivacyInfo.xcprivacy`): tracking off, no tracking domains, no collected data types. The one required-reason API is `UserDefaults`, declared with reason CA92.1 (the app's own setting).
- **App Store privacy label.** The answers for the App Store listing declare *Data Not Collected*.
- **Export compliance.** `ITSAppUsesNonExemptEncryption` is `NO`: the app only encrypts the user's own data with encryption built into iOS.

| Permission | Asked when | Used for |
| --- | --- | --- |
| Camera | First *Scan with Camera* | The document scanner, to photograph cards |
| Face ID | Turning on Face ID unlock | Releasing the Face ID copy of the master key |

The app never asks for photo library access. *Choose from Photos* uses the system picker, which runs outside the app and hands over only the pictures chosen. *Import from Files* gets access to the chosen files only.

**During testing.** TestFlight, which is Apple's service and not part of the app, collects install and session counts, crash reports and any feedback the tester sends, under Apple's TestFlight terms. None of it includes card data, unless a tester attaches a screenshot that shows a card.

## Backups, device migration and recovery

Cards move to a new iPhone only through an encrypted backup, and they can never be recovered without the PIN.

| Backup or transfer | Card files | Pepper | Face ID key | Result on the new iPhone |
| --- | --- | --- | --- | --- |
| iCloud Backup | Yes, encrypted | Yes | No | Cards open with the PIN; Face ID must be turned on again |
| Finder backup with *Encrypt local backup* on | Yes, encrypted | Yes | No | Same as iCloud Backup |
| Finder backup without encryption | Yes, encrypted | No | No | Cards can't be opened; the app reports the device key is missing |
| Restore to the same iPhone | Yes | Yes | No | Cards open with the PIN |

The pepper is deliberately not marked *this device only*, so that restoring an encrypted backup keeps the cards. The trade-off is in the threat model: whoever holds such a backup and its password, or the iCloud account, has everything except the PIN.

**Forgotten PIN.** There is no recovery path and no escrow. If Face ID is on, the user can still unlock and read the cards, but changing the PIN requires the current one. *Forgot PIN?* on the lock screen erases the data folder and both Keychain items so the app can be set up again.

**Deleting the app.** iOS removes the data folder. Keychain items can outlive an app's deletion on iOS; a leftover pepper on its own decrypts nothing, and setting up again replaces the vault.

## Limitations

These are known properties of version 1.0.0, not oversights hidden from users.

- **A 6-digit PIN is short.** One million values is enough against guessing on the device, where lockouts apply, but offline protection rests on the pepper staying secret, not on PBKDF2 alone.
- **Lockouts follow the device clock.** The lockout end time is compared with the phone's clock, so moving the clock forward shortens the wait. There is no wipe after a set number of failures.
- **Originals stay where they came from.** A picture chosen from Photos or Files is copied into the app, but the original remains in Photos or Files. Delete it there if it shouldn't stay.
- **Screenshots and screen recording** are not blocked while a card is open.
- **Memory while unlocked.** Decrypted cards and pictures are in the app's memory until it locks; keys are released, not explicitly overwritten.
- **Face ID is convenience.** It can be used without the user's cooperation in some situations; the PIN-only setting avoids that.
- **No independent audit** has been done. The design and code are public for review.

## Verification and references

- **Source code:** [github.com/dmetzger57/card-locker](https://github.com/dmetzger57/card-locker), MIT License. The cryptography is in `CardLockerKit/Sources/CardLockerCore` (`Crypto.swift`, `Vault.swift`, `EncryptedStore.swift`) and the Keychain use in `App/Keychain.swift`.
- **Self-checks:** `make checks` runs 52 checks on a Mac covering encryption round trips, tamper detection, wrong-PIN handling and lockout delays, PIN changes, and the encrypted store.
- **Privacy policy:** [dmetzger57.github.io/card-locker/privacy.html](https://dmetzger57.github.io/card-locker/privacy.html)
- **Further reading:** the OWASP Password Storage Cheat Sheet, source of the 600,000-iteration figure for PBKDF2-HMAC-SHA256, and Apple's Platform Security Guide on data protection classes and Keychain item accessibility.
