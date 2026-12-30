# Changelog

Versions are `major.minor[.patch]`, set with `make version V=…` (see README › Versioning).

## v1.0.0 — 2026-12-30

- Select and copy the text on card pictures in *Show Full Screen* (touch and hold, or Copy All Text). Copies
  stay on this iPhone and clear after two minutes. Full screen can now also be panned while zoomed.
- Import from Files now accepts PDFs: each page becomes one side of the card (first page front, second page back). Password-protected PDFs aren't supported.
- The app is now called Cardlatch everywhere (build 5). It was Card Locker, then cardInventory on the Home Screen.
  Existing cards and PINs are kept.
- Settings › About Cardlatch: version, MIT license, links to the source code and privacy policy.
- MIT License (`LICENSE`).
- App Store preparation: privacy manifest, copyright, `make archive`/`make upload`, and
  `docs/APP_STORE.md` with the release checklist and listing text.
- GitHub Pages site in `docs/` with the demo video, privacy policy and support page.

## v0.1 — 2026-12-03

First version.

- Unlock with a 6-digit PIN or Face ID. The app locks when it leaves the screen, and wrong PINs
  trigger escalating lockouts.
- Wallet-style card stack. Image cards have a front and/or a back (tap to flip, full screen with
  zoom). Virtual cards hold multi-line text with a color.
- Add cards with the document camera, from Photos or from Files. Rotate, replace or remove each side.
- Keywords: any number per card. Add, rename (merges with an existing keyword) and delete them, and
  filter the stack by any or all selected keywords.
- Reorder cards, change the PIN, and erase everything.
- All data in Documents/card-locker, encrypted with AES-256-GCM under a master key wrapped by
  PBKDF2(PIN) and a Keychain secret.
- Captioned demo video (`make demo-video`).
