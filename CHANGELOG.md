# Changelog

Versions are `major.minor[.patch]`, set with `make version V=…` (see README › Versioning).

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
