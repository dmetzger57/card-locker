# cardInventory User Guide

Version 1.0.0 (TestFlight beta) · December 2026

cardInventory is an iPhone app that keeps pictures of your cards and any text you want to keep, in a Wallet-style stack, encrypted on the phone behind a 6-digit PIN or Face ID. It has no account, no server and no internet connection: your cards never leave the iPhone except inside your own device backups.

Use it for the cards you carry (credit, insurance, loyalty, membership, ID) and for the ones you'd rather not carry. Its **virtual cards** hold text only, so anything you need to keep private and close at hand can be a card: Wi-Fi details, account numbers, a locker combination.

This guide covers version 1.0.0, a test release distributed through TestFlight. **cardInventory** is a working name and may change before release. Some screens still show the app's earlier name, *Card Locker*, such as Settings › About Card Locker.

## Installation

During testing, cardInventory is installed through Apple's free **TestFlight** app, not the App Store. You need an iPhone running iOS 17 or later and an invitation from the developer.

1. **Find your invitation.** Open the email from TestFlight inviting you to test cardInventory, on your iPhone. If you were sent a public link instead, tap the link. If you were added as a member of the developer's App Store Connect team, accept that invitation email first.
2. **Install TestFlight** from the App Store and sign in with your usual Apple Account.
3. **Accept and install.** Tap *View in TestFlight* in the email (or enter the redeem code it shows), then tap *Accept* and *Install*.
4. **Open cardInventory** from your Home Screen. An orange dot beside its name marks it as a beta.

**Updates.** New test builds appear in TestFlight. Turn on *Automatic Updates* on the app's TestFlight page to install them as they arrive. Your cards stay on the phone across updates.

**Expiry.** Each test build works for 90 days after it is uploaded. TestFlight shows the days remaining; install a newer build before it expires.

**Removing the app.** Deleting cardInventory deletes its cards from the phone. They remain only in device backups made before you deleted it (see *Backups and new phones*).

## First launch and configuration

The only setup is a 6-digit PIN; everything else is optional and lives in Settings.

### Choose a PIN

1. On first launch, enter any 6-digit PIN, then enter it again to confirm.
2. When asked, tap *Use Face ID* to unlock with your face, or *Not Now* to use the PIN only. You can change this later. On iPhones without Face ID, the app offers whatever the phone has instead.

Your PIN is the key to your cards and **cannot be recovered**. Pick one you will remember, and don't reuse your iPhone passcode if others know it.

### Settings

Tap the gear icon at the top left of the card stack to open Settings.

| Setting | Section | What it does |
| --- | --- | --- |
| Unlock with Face ID | Security | Turns Face ID unlock on or off. The PIN always works too. |
| Change PIN | Security | Asks for your current PIN, then a new one twice. Your cards are kept. |
| Lock Now | Security | Locks the app immediately. |
| Keywords | Cards | Add, rename and delete keywords (see *Organize with keywords*). |
| Reorder Cards | Cards | Drag cards into the order you want in the stack. |
| Erase All Cards and PIN | | Deletes every card, picture and the PIN from this iPhone. Cannot be undone. |
| About Card Locker | | Version and build number, the MIT license, links to the source code and privacy policy. |

The app locks itself every time it leaves the screen, so there is no auto-lock timer to set.

## Typical workflow

Day to day you unlock, add cards as you get them, tag them, and open one when you need it.

### Unlock

Open the app and look at the phone (Face ID) or enter your PIN. The card stack appears. It locks again as soon as you switch apps or lock the phone, and the app switcher hides your cards.

### Add an image card

Tap **+** at the top right of the stack and choose a source:

- **Scan with Camera.** The document camera finds the card's edges and straightens it. Scan the front, then the back, then tap *Save*.
- **Choose from Photos.** Pick one or two pictures; the first becomes the front.
- **Import from Files.** Pick one or two image files, front first, or a PDF: its first page becomes the front and its second page, if any, the back.

The card editor opens. Give the card a name (for example *Visa* or *Aetna*), add keywords, and optionally add notes. Each side can be replaced from the camera, Photos or Files, rotated, or removed. Tap *Save*.

### Organize with keywords

Keywords group cards, for example *credit*, *insurance* and *shopping*. A card can have any number of them.

- Add keywords in the card editor, or under Settings › Keywords.
- In Settings › Keywords, swipe a keyword to rename or delete it. Renaming a keyword to one that already exists merges the two. Deleting a keyword removes it from cards but keeps the cards.
- Change the order of the stack under Settings › Reorder Cards.

### Find a card

Tap keyword chips above the stack to show only matching cards. The filter menu next to the chips chooses whether a card must have **Any Selected Keyword** or **All Selected Keywords**. *Show All Cards* clears the filter.

### Use a card

1. Tap a card in the stack to open it.
2. Tap the card, or use *Front* and *Back*, to flip between sides.
3. Tap **Show Full Screen** to show it on black with pinch zoom, for a cashier, a front desk or a barcode scanner.
4. To copy text from the picture, such as a card number, open it full screen, then touch and hold the text to select it and tap **Copy Selected Text**. **Copy All Text** copies everything found on that side. Check copied numbers against the card: text recognition can misread a character.
5. Tap *Edit* to change it, or *Delete Card* to remove it and its pictures from the phone.

## Virtual cards: keep any information as a card

A virtual card is a card made of text instead of pictures, so anything you can type can live in the stack, encrypted and behind your PIN like every other card. It has a name, any number of lines of text, a colour and keywords. It needs no physical card at all.

### Create one

1. Tap **+** and choose **New Virtual Card**.
2. Enter a name, such as *Home Wi-Fi*.
3. Type the text under *Card Information*. Line breaks are kept, so you can lay it out as label and value lines.
4. Pick a colour: blue, indigo, purple, pink, red, orange, yellow, green, teal or graphite. The *Preview* shows the finished card.
5. Add keywords and tap *Save*.

An existing card can be switched between *Image Card* and *Virtual Card* with the *Type* control in the editor.

### Copy without leaving a trace

Open a virtual card and tap **Copy** to put its text on the clipboard. The copy stays on this iPhone only, so it isn't shared with your other devices through Universal Clipboard, and iOS clears it after two minutes. Text copied from a card picture is treated the same way.

### Ideas

| Card | What to put on it |
| --- | --- |
| Home Wi-Fi | Network name and password, to read out to guests |
| Library or gym membership | Member number, branch, renewal date |
| Frequent flyer and hotel programs | Program, number, status level |
| Medical | Blood type, allergies, medications, doctor's phone number |
| Emergency contacts | Names and numbers, for when your phone's contacts aren't to hand |
| Car | Licence plate, VIN, insurance policy number, roadside assistance number |
| Locks and codes | Gym locker combination, bike lock, garage door code |
| Passport details | Number, issue and expiry dates, for travel forms |
| Recovery codes | Backup codes for an account's two-step sign-in |

A virtual card has no barcode. For a loyalty card the cashier scans, add it as an image card and use *Show Full Screen*.

## Data security

Every card, picture and keyword is encrypted with AES-256-GCM on the iPhone, and only your PIN or your face can unlock the key. The app makes no network connections and collects no data; Apple's privacy label for it reads *Data Not Collected*.

![How cardInventory unlocks your cards: the PIN path and the Face ID path both lead to the master key](user-guide-security.svg)

Both paths end at the same master key; without your PIN or an enrolled face, the files on the phone stay sealed.

### How your PIN protects the cards

- **A random master key** of 256 bits encrypts every file. AES-256-GCM also detects any change to a file, so tampering shows up as a failure to open, not as altered cards.
- **The PIN is never stored.** It is stretched with PBKDF2-HMAC-SHA256 over 600,000 rounds with a random salt, then mixed (HKDF) with a 32-byte secret held in the iOS Keychain. The result unwraps the master key.
- **The Keychain secret** means the app's files alone are not enough to guess your PIN: someone who copies them off the phone has nothing to test guesses against.
- **Face ID** releases a separate copy of the master key that iOS keeps in the Keychain for the faces enrolled now. If a face is added or removed, iOS cancels that copy and the app asks for the PIN.
- **iOS file protection** (Complete) keeps the files unreadable whenever the phone is locked.

### What the app does to protect you while in use

- Locks whenever it leaves the screen, and hides your cards in the app switcher.
- Slows down guessing: 5 wrong PINs are free, then the keypad locks for 30 seconds, 1 minute, 5 minutes, 15 minutes, then 1 hour after each further wrong PIN.
- Keeps copied text on this iPhone only and clears it after two minutes.

### Where the data lives

All data is in the app's own storage on the iPhone, in a folder named *card-locker*:

| File | Contents |
| --- | --- |
| vault.json | Wrapped master key, PIN salt, failed-attempt count. No PIN. |
| library.enc | Card names, text, colours and keywords, encrypted |
| images/…-front.enc, images/…-back.enc | Card pictures, encrypted |

### Backups and new phones

- iCloud and computer backups include the encrypted files.
- An **encrypted** backup (iCloud backups, or a Finder backup with *Encrypt local backup* on) also carries the Keychain secret. Restore it to a new iPhone and unlock with your PIN, then turn Face ID on again.
- An **unencrypted** Finder backup carries no Keychain items, so the cards in it can't be opened.

### If you forget your PIN

No one can recover the cards, including the developer: there is no copy of your PIN or key anywhere else. If Face ID is on, you can still unlock with it and use your cards, but changing the PIN needs the current one. To start again with a new PIN, tap *Forgot PIN?* on the lock screen to erase everything and start over.

### Built to be checked

The app uses Apple's CryptoKit and CommonCrypto rather than its own cryptography, and its source code is public under the MIT License.

## Troubleshooting and support

| Problem | What to do |
| --- | --- |
| The keypad says to wait | Too many wrong PINs. Wait out the timer shown; each further wrong PIN makes the next wait longer, up to 1 hour. |
| Face ID stopped working and the app asks for the PIN | A face was added or removed in iOS settings, which cancels Face ID unlock. Enter the PIN, then turn *Unlock with Face ID* back on in Settings. |
| The app opens to the lock screen every time | Expected: it locks whenever it leaves the screen. |
| Scan with Camera isn't offered or won't start | Allow camera access under iOS Settings › cardInventory › Camera. |
| Pasted text disappeared | Copied card text is cleared after two minutes. Copy it again. |
| The app won't open and TestFlight says it expired | The test build is past its 90 days. Install the newer build from TestFlight; your cards are kept. |
| Cards missing after moving to a new iPhone | Restore from an encrypted backup (see *Backups and new phones*). Unencrypted backups can't carry the cards. |

### Feedback during testing

- Take a screenshot in the app, tap its preview and choose *Share Beta Feedback*.
- Or open TestFlight, choose cardInventory and tap *Send Beta Feedback*.
- Crash reports are sent through TestFlight if you allow them.

### Links

- [Support and demo video](https://dmetzger57.github.io/card-locker/)
- [Privacy policy](https://dmetzger57.github.io/card-locker/privacy.html)
- [Source code and MIT License](https://github.com/dmetzger57/card-locker)
