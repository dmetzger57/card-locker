# Releasing to the App Store

Status: **in TestFlight, not yet submitted to the App Store.** The name is saved in App Store
Connect. Left to do: steps 4 to 8 under *Release steps*.

## Already done in the repo

| Requirement | Where |
|---|---|
| 1024×1024 app icon, no transparency | `App/Assets.xcassets/AppIcon.appiconset` |
| Privacy manifest (no tracking, no data collected, UserDefaults reason `CA92.1`) | `App/PrivacyInfo.xcprivacy` |
| Usage descriptions for camera and Face ID | `make_xcodeproj.py` (`INFOPLIST_KEY_NS…UsageDescription`) |
| Export compliance: `ITSAppUsesNonExemptEncryption = NO` | `make_xcodeproj.py` (see below) |
| Copyright string, category (Finance), iPhone only, iOS 17+ | `make_xcodeproj.py` |
| Demo data and `-demo` launch arguments compiled into Debug builds only | `App/DemoData.swift` (`#if DEBUG`) |
| Privacy policy, support and marketing pages | `docs/` served by GitHub Pages |
| Version/build numbering | `VERSION`, `BUILD`, `make version` |
| Archive and upload | `make archive`, `make upload`, `ExportOptions.plist` |

**Export compliance.** The app encrypts only the user's own data on the device, using Apple's
CryptoKit and CommonCrypto (AES-GCM, PBKDF2, HKDF). Encryption provided by Apple's operating system
is exempt, so `ITSAppUsesNonExemptEncryption` is `NO` and App Store Connect won't ask about
encryption for each build. If the app ever adds its own crypto library or network encryption,
revisit this.

## Release steps

1. **Team ID.** If the paid team's ID isn't `NLHV6235N5`, run
   `python3 make_xcodeproj.py --team <ID>` and change `teamID` in `ExportOptions.plist`.
   The bundle ID is `com.dmetzger57.cardlocker`; register it under Certificates, Identifiers &
   Profiles (Xcode does this automatically with `-allowProvisioningUpdates`).
2. **Version.** The first public release is 1.0.0. For another build of it, run
   `make version V=1.0.0` again: that only raises the build number.
3. **App record.** In App Store Connect › Apps › +, the app is *Cardlatch: Private Card Vault*, with the bundle ID above,
   SKU `card-locker`, primary language English (U.S.).
4. **Build.** `make archive`, then `make upload` (or Xcode › Organizer › Distribute App ›
   App Store Connect). The build appears in TestFlight after processing; test it on a device.
5. **Metadata.** Fill in the listing from *App Store metadata* below.
6. **Screenshots.** At least one set for the 6.9" iPhone display (1320 × 2868 portrait). Take them
   in the *iPhone 17 Pro Max* or newer Simulator with `make demo SIM="iPhone 18 Pro Max"` (fictional
   sample cards, PIN 123456) and ⌘S in the Simulator. Suggested shots: card stack, card detail,
   full-screen card, virtual card, keyword filter, lock screen.
7. **App Privacy.** Answer *No, we do not collect data from this app*. The label will read
   **Data Not Collected**.
8. **Submit for review** with the notes below.

## App Store metadata

- **Name (30):** Cardlatch: Private Card Vault
- **Subtitle (30):** Cards encrypted on your iPhone
- **Category:** Finance (secondary: Utilities)
- **Price:** Free
- **Age rating:** 4+ (answer "None" to every content question)
- **Privacy policy URL:** https://dmetzger57.github.io/card-locker/privacy.html
- **Support URL:** https://dmetzger57.github.io/card-locker/
- **Marketing URL:** https://dmetzger57.github.io/card-locker/
- **Copyright:** 2026 Dennis Metzger
- **Keywords (100):** wallet,loyalty,insurance,membership,ID,scan,secure,encrypted,PIN,Face ID,credit,holder,copy text

**Promotional text (170):**
Keep pictures of every card you carry — and the ones you don't — locked behind Face ID and
encrypted on your iPhone.

**Description:**

```
Cardlatch keeps pictures of your cards — credit, insurance, loyalty, membership, ID — and
text-only "virtual cards" in a Wallet-style stack, behind a 6-digit PIN or Face ID.

ADD CARDS YOUR WAY
• Scan the front and back with the document camera, which finds the edges and straightens the card
• Choose pictures from Photos, or images and PDFs from Files
• Make virtual cards for membership numbers, Wi-Fi details and anything else that's just text

USE THEM
• Tap a card to open it and flip between front and back
• Show it full screen with zoom, for a cashier or a scanner
• Select and copy the text on a card picture, or copy a virtual card's text
• Copied text stays on this iPhone's clipboard and clears after two minutes

STAY ORGANIZED
• Give cards keywords and filter the stack by any or all of them
• Rename, merge and delete keywords, and reorder your cards

PRIVATE BY DESIGN
• Every card and picture is encrypted with AES-256-GCM on your iPhone
• Your PIN is never stored; wrong PINs trigger escalating lockouts
• The app locks whenever it leaves the screen and hides its content in the app switcher
• No account, no servers, no analytics, no ads. Cardlatch collects no data at all

Cardlatch is free and open source under the MIT License:
https://github.com/dmetzger57/card-locker
```

**Notes for App Review:**

```
Cardlatch stores everything on the device and has no account or server. On first launch, create
any 6-digit PIN (e.g. 123456). Add a card with + › Choose from Photos (or Scan with Camera on a
device), or + › New Virtual Card for a text-only card. Settings (gear icon) has Face ID, Change PIN,
Keywords, Reorder Cards, Erase, and About (license, source code and privacy policy links).

The app stores pictures of cards for the user's own reference. They are encrypted on the device and
never sent anywhere. The app does not make payments or connect to any bank or card issuer.
```
