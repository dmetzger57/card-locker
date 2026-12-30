import XCTest

/// Walks through the app's features at a watchable pace. `make demo-video` records the Simulator while
/// this runs and turns the CAPTION lines it prints into on-screen captions.
/// Needs a freshly installed app, the Bayside Fitness pictures in the Simulator's Photos library,
/// and DEMO_ASSETS (passed as TEST_RUNNER_DEMO_ASSETS) pointing at the scripts/demo_cards.swift output.
final class DemoTour: XCTestCase {
    private let app = XCUIApplication()

    private func caption(_ text: String) {
        print("CAPTION|\(Date().timeIntervalSince1970)|\(text)")
    }

    private func pause(_ seconds: Double) {
        Thread.sleep(forTimeInterval: seconds)
    }

    private func tap(_ element: XCUIElement, _ what: String, timeout: Double = 6) {
        guard element.exists || element.waitForExistence(timeout: timeout) else {
            print(app.debugDescription)
            XCTFail("Missing: \(what)")
            return
        }
        element.tap()
    }

    private func typePin(_ pin: String) {
        for digit in pin {
            app.buttons[String(digit)].tap()
            pause(0.2)
        }
    }

    /// Cards overlap in the stack: tap the visible top strip, not the middle.
    private func tapCard(_ title: String) {
        let card = app.scrollViews.buttons[title]
        XCTAssertTrue(card.waitForExistence(timeout: 5), "card \(title)")
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap()
    }

    /// Forms create rows lazily: swipe up until the element exists (tapping scrolls it fully into view).
    private func scrollTo(_ element: XCUIElement) {
        for _ in 0..<8 where !element.exists {
            app.collectionViews.firstMatch.swipeUp()
        }
    }

    /// A row in Settings › Keywords ("travel, 1 card").
    private func keywordRow(_ keyword: String) -> XCUIElement {
        app.collectionViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(keyword),")).firstMatch
    }

    private func goBack() {
        tap(app.navigationBars.buttons.element(boundBy: 0), "back button")
    }

    func testDemoTour() throws {
        continueAfterFailure = false
        let assets = ProcessInfo.processInfo.environment["DEMO_ASSETS"] ?? ""
        app.launchArguments = ["-demoSeed", "-demoAssets", assets]
        app.launch()

        // MARK: Setup
        caption("Cardlatch: your cards, locked behind a PIN or Face ID")
        pause(3)
        caption("First launch: create a 6-digit PIN")
        pause(1)
        typePin("123456")
        pause(0.8)
        typePin("123456")
        let useFaceID = app.alerts.buttons["Use Face ID"]
        if useFaceID.waitForExistence(timeout: 5) {
            caption("Turn on Face ID to unlock without the PIN")
            pause(2.5)
            useFaceID.tap()
        }

        // MARK: Wallet
        caption("Your cards stack like Wallet")
        pause(3.5)

        caption("Filter by keyword")
        tap(app.buttons["credit"], "credit chip")
        pause(1.8)
        tap(app.buttons["health"], "health chip")
        caption("Cards with any of the selected keywords…")
        pause(2.5)
        tap(app.buttons["Filter options"], "filter menu")
        pause(1.2)
        tap(app.buttons["All Selected Keywords"], "match all")
        caption("…or with all of them")
        pause(2.5)
        tap(app.buttons["Filter options"], "filter menu")
        pause(1)
        tap(app.buttons["Any Selected Keyword"], "match any")
        pause(0.5)
        tap(app.buttons["All"], "All chip")
        pause(1.5)

        // MARK: Image card
        caption("Tap a card to open it")
        pause(1)
        tapCard("Northwind Platinum")
        pause(2)
        caption("Tap the card to flip between front and back")
        tap(app.descendants(matching: .any)["card-front"].firstMatch, "card front")
        pause(2.5)
        tap(app.descendants(matching: .any)["card-back"].firstMatch, "card back")
        pause(2)
        caption("Show it full screen, for a cashier or a scanner")
        tap(app.buttons["Show Full Screen"], "full screen")
        pause(2)
        let picture = app.images["Northwind Platinum – Front"]
        picture.doubleTap()
        pause(2)
        picture.doubleTap()
        pause(1.5)
        caption("Touch and hold text on the picture to select it")
        XCTAssertTrue(app.buttons["Copy All Text"].waitForExistence(timeout: 15), "text recognized")
        // the start of the card number
        picture.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.62)).press(forDuration: 1.2)
        pause(2)
        caption("Copies stay on this iPhone and clear after two minutes")
        tap(app.buttons["Copy Selected Text"], "copy selected text")
        pause(2.5)
        tap(app.buttons["Done"], "done")
        pause(1)
        goBack()
        pause(1)

        caption("Insurance cards keep both sides, plus notes")
        tapCard("Contoso Health")
        pause(2)
        tap(app.segmentedControls.buttons["Back"], "back side")
        pause(2.5)
        goBack()
        pause(1)

        // MARK: Virtual card
        caption("Virtual cards hold only text, like Wi-Fi details")
        tapCard("Home Wi-Fi")
        pause(2.5)
        caption("Copy keeps it on this iPhone and clears the clipboard after 2 minutes")
        tap(app.buttons["Copy"], "copy")
        pause(2.5)
        goBack()
        pause(1)

        // MARK: Import from Photos
        caption("Add a card: scan it with the camera, or import from Photos or Files")
        tap(app.buttons["Add Card"], "add menu")
        pause(3)
        tap(app.buttons["Choose from Photos"], "photos")
        caption("Pick the front, then the back")
        pause(2.5)
        let photos = app.scrollViews.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo'"))
        XCTAssertTrue(photos.firstMatch.waitForExistence(timeout: 8), "photo grid")
        // newest first: the back was added last
        photos.element(boundBy: 1).tap()
        pause(1)
        photos.element(boundBy: 0).tap()
        pause(1.2)
        tap(app.buttons["Add"], "add photos")
        let title = app.textFields["Card name (e.g. Visa, Aetna, Costco)"]
        XCTAssertTrue(title.waitForExistence(timeout: 6), "editor")
        caption("Name it and add keywords")
        pause(1.5)
        title.tap()
        title.typeText("Bayside Fitness\n")
        pause(1)
        let newKeyword = app.textFields["New keyword"]
        scrollTo(newKeyword)
        pause(1)
        tap(newKeyword, "new keyword")
        newKeyword.typeText("fitness\n")
        pause(1)
        scrollTo(app.collectionViews.buttons["membership"])
        tap(app.collectionViews.buttons["membership"], "membership keyword")
        pause(1.5)
        tap(app.buttons["Save"], "save")
        caption("Saved, and encrypted on your iPhone")
        pause(3)

        // MARK: New virtual card
        caption("Or add a virtual card with just text")
        tap(app.buttons["Add Card"], "add menu")
        pause(1.2)
        tap(app.buttons["New Virtual Card"], "virtual")
        let virtualTitle = app.textFields["Card name (e.g. Visa, Aetna, Costco)"]
        XCTAssertTrue(virtualTitle.waitForExistence(timeout: 5))
        virtualTitle.tap()
        virtualTitle.typeText("Gym Locker")
        pause(0.5)
        tap(app.textViews.firstMatch, "text editor")
        app.textViews.firstMatch.typeText("Locker 112\nCombo 24-07-31")
        pause(1)
        tap(app.buttons["Orange"], "orange")
        pause(1.5)
        scrollTo(app.collectionViews.buttons["fitness"])
        pause(0.8)
        tap(app.collectionViews.buttons["fitness"], "fitness keyword")
        pause(1)
        tap(app.buttons["Save"], "save")
        pause(2)
        tap(app.buttons["fitness"], "fitness chip")
        caption("Both new cards share the “fitness” keyword")
        pause(3)
        tap(app.buttons["All"], "All chip")
        pause(1)

        // MARK: Keywords
        caption("Manage keywords: add, rename, delete")
        tap(app.buttons["Settings"], "settings")
        pause(1.5)
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Keywords'")).firstMatch, "keywords")
        pause(2)
        tap(keywordRow("travel"), "travel")
        pause(1)
        let renameField = app.alerts.textFields.firstMatch
        XCTAssertTrue(renameField.waitForExistence(timeout: 4))
        renameField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "vacation")
        pause(1)
        tap(app.alerts.buttons["Rename"], "rename")
        caption("Renaming updates every card that uses it")
        pause(2)
        keywordRow("home").swipeLeft()
        pause(1)
        tap(app.collectionViews.buttons["Delete"], "delete swipe")
        pause(1)
        tap(app.buttons["Delete Keyword"], "confirm delete")
        caption("Deleting removes it from cards, and keeps the cards")
        pause(2)
        tap(app.buttons["Add Keyword"], "add keyword")
        pause(0.8)
        app.alerts.textFields.firstMatch.typeText("work")
        tap(app.alerts.buttons["Add"], "add")
        pause(2)
        goBack()
        pause(1)

        // MARK: Locking
        caption("Settings: Face ID, change PIN, reorder cards, lock now")
        pause(3)
        tap(app.buttons["Done"], "done")
        pause(1)
        caption("It locks itself whenever you leave the app")
        XCUIDevice.shared.press(.home)
        pause(2.5)
        app.activate()
        caption("Unlock with Face ID")
        pause(4)
        if !app.buttons["Add Card"].waitForExistence(timeout: 3) {
            typePin("123456") // Face ID wasn't available
        }
        pause(1.5)

        tap(app.buttons["Settings"], "settings")
        pause(1)
        let faceID = app.switches.firstMatch
        if faceID.waitForExistence(timeout: 3) {
            caption("Face ID is optional: turn it off to always use the PIN")
            pause(1.5)
            faceID.switches.firstMatch.tap()
            pause(2)
        }
        tap(app.buttons["Lock Now"], "lock now")
        caption("Or with your PIN. Wrong PINs are counted and slow down guessing")
        pause(1.5)
        typePin("111111")
        pause(2)
        typePin("123456")
        pause(2)
        caption("Cardlatch: everything encrypted, only on your iPhone")
        pause(4)
    }
}
