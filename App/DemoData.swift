#if DEBUG
import CardLockerCore
import UIKit

/// Debug builds only.
/// - `-demo`: set up PIN 123456 with sample cards and unlock, e.g.
///   `xcrun simctl launch booted com.dmetzger57.cardlocker -demo`.
/// - `-demoSeed`: add the sample cards when the PIN is set up through the normal screens (demo video).
/// - `-demoAssets <dir>`: card pictures from `scripts/demo_cards.swift` (Simulator only: it reads the Mac's disk).
/// - `-demoSelect <keyword>`, `-demoOpen <card title>`, `-demoSheet editor|virtual|settings|keywords`.
extension AppModel {
    static let demoPin = "123456"

    func runDemoIfRequested() async {
        guard ProcessInfo.processInfo.arguments.contains("-demo"), phase != .unlocked else { return }
        do {
            if vault.isSetUp {
                try await unlock(pin: Self.demoPin)
            } else {
                try await setUp(pin: Self.demoPin)
                offerBiometrics = false
            }
        } catch {
            lockMessage = "Demo: \(error.localizedDescription)"
        }
    }

    /// Called right after a new PIN is set up.
    func seedDemoCardsIfRequested() {
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-demo") || args.contains("-demoSeed") else { return }
        try? store?.seedDemoCards(assets: UserDefaults.standard.string(forKey: "demoAssets"))
    }
}

extension CardStore {
    func seedDemoCards(assets: String?) throws {
        func image(_ name: String, fallback color: UIColor, title: String) -> UIImage {
            if let assets, let image = UIImage(contentsOfFile: "\(assets)/\(name).png") { return image }
            return Self.plainImage(title: title, color: color, side: name.hasSuffix("back") ? "BACK" : "FRONT")
        }
        let imageCards: [(Card, String, UIColor)] = [
            (Card(title: "Northwind Platinum", text: "Rewards: 2x on travel", keywords: ["credit", "travel"]), "northwind", .systemIndigo),
            (Card(title: "Contoso Health", text: "Group 88123 · RxBIN 610014", keywords: ["insurance", "health"]), "contoso", .systemBlue),
            (Card(title: "FreshMart Rewards", keywords: ["shopping", "membership"]), "freshmart", .systemGreen),
        ]
        let virtualCards = [
            Card(title: "Library Card", isVirtual: true, text: "Member #: 2938 4471 0092\nBranch: Main Street\nRenew by: June 2027", color: "purple", keywords: ["membership"]),
            Card(title: "Home Wi-Fi", isVirtual: true, text: "Network: Maple-5G\nPassword: correct-horse-battery\nRouter admin: 192.168.1.1", color: "teal", keywords: ["home"]),
        ]
        for card in virtualCards { try save(card, front: .keep, back: .keep) }
        for (card, slug, color) in imageCards.reversed() {
            try save(card, front: .set(image("\(slug)-front", fallback: color, title: card.title)),
                     back: .set(image("\(slug)-back", fallback: color.withAlphaComponent(0.7), title: card.title)))
        }
    }

    private static func plainImage(title: String, color: UIColor, side: String) -> UIImage {
        let size = CGSize(width: 856, height: 540)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor.white.setFill(); ctx.fill(CGRect(origin: .zero, size: size))
            color.setFill(); ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 54), .foregroundColor: UIColor.white]
            (title.uppercased() as NSString).draw(at: CGPoint(x: 44, y: 34), withAttributes: attrs)
            let small: [NSAttributedString.Key: Any] = [.font: UIFont.monospacedSystemFont(ofSize: 40, weight: .medium), .foregroundColor: UIColor.white]
            ("\(side)   0000 1234 5678 9010" as NSString).draw(at: CGPoint(x: 44, y: 400), withAttributes: small)
        }
    }
}
#endif
