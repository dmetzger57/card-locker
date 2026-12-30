# Card Locker

An iPhone app, modeled on Wallet, that keeps pictures of your cards (credit, insurance, loyalty,
membership, ID…) and text-only "virtual cards" behind a 6-digit PIN or Face ID, encrypted on the phone.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: iOS 17+](https://img.shields.io/badge/iOS-17%2B-lightgrey.svg)
![App Store: coming soon](https://img.shields.io/badge/App%20Store-coming%20soon-lightgrey.svg)

## ▶ Demo video

<p align="center">
  <a href="https://dmetzger57.github.io/card-locker/">
    <img src="docs/demo-poster.jpg" width="300" alt="Card Locker demo video: tap to play">
  </a>
</p>

<p align="center">
  <b><a href="https://dmetzger57.github.io/card-locker/">Watch the 3:20 captioned tour</a></b>
  · <a href="docs/card-locker-demo.mp4">MP4 file</a>
</p>

## Features

- **Unlock** with a 6-digit PIN or Face ID (Touch ID/Optic ID where that's what the device has).
  The app locks whenever it leaves the screen, and hides its content in the app switcher.
- **Card stack** like Wallet: each card shows its top strip, and you tap one to open it.
- **Image cards** have a front, a back, or both. Tap the card (or use Front/Back) to flip it.
  **Show Full Screen** opens it on black with pinch zoom, for a cashier or a scanner.
  There, touch and hold text on the picture to select and copy it, or tap **Copy All Text**
  (Live Text, read on the device).
- **Virtual cards** hold only multi-line text (membership numbers, Wi-Fi details…) on a colored face.
  **Copy** puts the text on this device's clipboard only and clears it after two minutes, as does
  copying from a card picture.
- **Add cards** with the + menu:
  - **Scan with Camera**: the document camera finds the card's edges and straightens it.
    Scan the front, then the back, then tap Save.
  - **Choose from Photos**: pick one or two pictures, front first.
  - **Import from Files**: one or two image files, or a PDF (each page is one side).
  - **New Virtual Card**.
  In the editor, each side can be replaced (camera/Photos/Files), rotated or removed.
- **Keywords**: give a card any number of keywords. Add them in the card editor or under
  Settings › Keywords, where you can also add, rename (renaming onto an existing keyword merges
  them) and delete them. Deleting a keyword removes it from cards but keeps the cards.
- **Filter** with the keyword chips above the stack. The filter menu chooses whether a card must have
  *any* or *all* of the selected keywords, and links to keyword management.
- **Settings**: Face ID on/off, change PIN, lock now, keywords, reorder cards, and erase everything.

## Security

Everything lives in the app's `Documents/card-locker` folder:

```
card-locker/
  vault.json                  wrapped master key, PIN salt, failed-attempt state (no PIN)
  library.enc                 cards + keywords (JSON), encrypted
  images/<id>-front.enc       JPEG, encrypted
  images/<id>-back.enc        JPEG, encrypted
```

- A random 256-bit **master key** encrypts every file with **AES-256-GCM**, which also detects
  tampering. Files are written with iOS Complete file protection, so they can only be read while
  the phone is unlocked.
- The master key is stored only **wrapped** with a key derived from your PIN: PBKDF2-HMAC-SHA256
  (600,000 iterations, random salt), then HKDF with a 32-byte secret ("pepper") kept in the Keychain.
  The PIN itself is never stored. Without the Keychain pepper, the files alone are not enough to
  guess the PIN offline.
- **Face ID** releases a copy of the master key that's stored in the Keychain with
  `biometryCurrentSet`. If you add or remove a face, iOS invalidates it and the app asks for the PIN.
- **Wrong PINs**: 5 are free, then each one locks the PIN pad for 30 s, 1 min, 5 min, 15 min,
  then 1 h.
- **Forgot PIN**: the data can't be recovered. "Forgot PIN?" on the lock screen erases everything
  so you can start over. Face ID still works if it was turned on.
- **Backups**: the encrypted files go into iCloud/Finder backups. An *encrypted* backup also
  carries the Keychain pepper, so restoring to a new iPhone keeps your cards (unlock with the PIN,
  then turn Face ID on again). An unencrypted backup carries no Keychain items, so the cards in it
  can't be opened.

## Project layout

| Path | What |
|---|---|
| `CardLockerKit/Sources/CardLockerCore/` | Model (`Card`, `Library` keyword/filter rules), `Crypto`, `Vault` (PIN, lockout), `EncryptedStore` (files). No UI. |
| `CardLockerKit/Sources/Checks/` | Self-checks of the core, run on the Mac (`make checks`). |
| `App/` | SwiftUI app: `AppModel` (lock state), `CardStore` (unlocked library + image cache), `Keychain` (pepper, Face ID key), `Views/`. New files are picked up by Xcode automatically. |
| `App/PrivacyInfo.xcprivacy` | Privacy manifest: no tracking, no data collected. |
| `docs/` | Demo video, and the GitHub Pages site (video page, privacy policy, support). |
| `make_xcodeproj.py` | Generates `CardLocker.xcodeproj` (team, bundle id, Info.plist keys, version from `VERSION`). |
| `scripts/make_icon.swift` | Draws the app icon. |

## Building

Requires Xcode 16 or later. The app targets iOS 17 and later, iPhone only.

```sh
make checks     # core self-checks
make build      # compile for the Simulator
make sim        # run in the Simulator (no Face ID or camera there; Photos/Files work)
make demo       # Simulator with sample cards, PIN 123456 (Debug builds only)
make version V=0.2   # set the version (see Versioning)
make demo-video # re-record docs/card-locker-demo.mp4 (see below)
make archive    # App Store archive into dist/ (see docs/APP_STORE.md)
make upload     # upload that archive to App Store Connect
make devices    # list connected devices
make install DEVICE=<identifier>   # build, install and open on your iPhone
```

Or open `CardLocker.xcodeproj` in Xcode, choose your iPhone as the run destination, and press ⌘R.
Signing uses team `NLHV6235N5`. Pass a different one with `python3 make_xcodeproj.py --team <ID>`.
With a free Personal Team, an installed build stops opening after 7 days. Reinstall it, and your
cards stay because they live in the app's Documents folder.

## App Store

Card Locker is being prepared for the App Store; the Apple Developer Program membership is pending.
The checklist, metadata, review notes and release steps are in [docs/APP_STORE.md](docs/APP_STORE.md).
The privacy policy is at <https://dmetzger57.github.io/card-locker/privacy.html>: the app collects
no data.

## Versioning

The current version is in `VERSION` (e.g. `0.1`). `BUILD` holds the build number, which goes up by one
with every version. Both are written into the Xcode project, and the app shows them in Settings
(`0.1 (1)`) and on the lock screen.

To release a new version:

1. `make version V=0.2` sets `VERSION`, bumps `BUILD` and regenerates the Xcode project.
2. Add a `## v0.2` section to `CHANGELOG.md`.
3. Run `make check`. It also verifies that the project and the changelog match `VERSION`.
4. Commit, then tag and push: `git tag -a v0.2 -m "Card Locker v0.2" && git push --follow-tags`.

## Demo video

`make demo-video` records `docs/card-locker-demo.mp4`. A UI test (`UITests/DemoTour.swift`) taps
through the app in a dedicated "Card Locker Demo" Simulator while `simctl` records the screen, then
`scripts/demo_video.sh` adds the captions the test logs. The cards are fictional, drawn by
`scripts/demo_cards.swift`. The script turns on Face ID in that Simulator and approves every Face ID
prompt. Requires `ffmpeg`. To redo only the captions and layout from the last recording, run
`COMPOSE_ONLY=1 scripts/demo_video.sh`.

## License

Card Locker is free, open-source software under the [MIT License](LICENSE). © 2026 Dennis Metzger.
The app shows the license, and links to this repository and the privacy policy, under
Settings › About Card Locker. `make check` verifies that the license in the app matches `LICENSE`.
