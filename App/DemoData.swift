#if DEBUG
import CardLockerCore
import UIKit

/// Debug builds only: launch with `-demo` to set up PIN 123456 with sample cards and unlock,
/// e.g. `xcrun simctl launch booted com.dmetzger57.cardlocker -demo`. Add `-demoSelect <keyword>`
/// or `-demoOpen <title>` to land on a filtered list or a card.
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
                try store?.seedDemoCards()
            }
        } catch {
            lockMessage = "Demo: \(error.localizedDescription)"
        }
    }
}

extension CardStore {
    func seedDemoCards() throws {
        let cards: [(Card, UIColor?)] = [
            (Card(title: "Home Wi-Fi", isVirtual: true, text: "Network: Maple-5G\nPassword: correct-horse-battery\nRouter admin: 192.168.1.1", color: "teal", keywords: ["home"]), nil),
            (Card(title: "Library Card", isVirtual: true, text: "Member #: 2938 4471 0092\nPIN at desk: ask\nBranch: Main Street", color: "purple", keywords: ["membership"]), nil),
            (Card(title: "Grocery Rewards", text: "Phone lookup works too.", keywords: ["shopping", "membership"]), .systemGreen),
            (Card(title: "Health Insurance", text: "Group 88123\nRx BIN 610014", keywords: ["insurance", "health"]), .systemBlue),
            (Card(title: "Travel Visa", keywords: ["credit", "travel"]), .systemIndigo),
        ]
        for (card, color) in cards.reversed() {
            let front: ImageEdit = color.map { .set(Self.demoImage(title: card.title, color: $0, side: "FRONT")) } ?? .keep
            let back: ImageEdit = color.map { .set(Self.demoImage(title: card.title, color: $0.withAlphaComponent(0.7), side: "BACK")) } ?? .keep
            try save(card, front: front, back: back)
        }
    }

    private static func demoImage(title: String, color: UIColor, side: String) -> UIImage {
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
