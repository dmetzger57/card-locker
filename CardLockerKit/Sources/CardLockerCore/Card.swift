import Foundation

/// One side of a card. Either side may be missing: a card can have only a front, only a back, or both.
public enum CardSide: String, Codable, Sendable, CaseIterable, Identifiable {
    case front, back
    public var id: String { rawValue }
    public var label: String { self == .front ? "Front" : "Back" }
}

/// A card in the locker. Image cards carry encrypted front/back pictures (stored as separate files);
/// virtual cards carry only multi-line text.
public struct Card: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    /// `true` for a text-only card. A virtual card has no images.
    public var isVirtual: Bool
    /// The card's information for a virtual card; optional notes for an image card.
    public var text: String
    /// Name of the face color used when the card has no image (see `CardColor` in the app).
    public var color: String
    public var hasFront: Bool
    public var hasBack: Bool
    public var keywords: [String]
    public var created: Date
    public var modified: Date

    public init(id: UUID = UUID(), title: String = "", isVirtual: Bool = false, text: String = "",
                color: String = "blue", hasFront: Bool = false, hasBack: Bool = false,
                keywords: [String] = [], created: Date = Date(), modified: Date = Date()) {
        self.id = id
        self.title = title
        self.isVirtual = isVirtual
        self.text = text
        self.color = color
        self.hasFront = hasFront
        self.hasBack = hasBack
        self.keywords = keywords
        self.created = created
        self.modified = modified
    }

    public func has(_ side: CardSide) -> Bool { side == .front ? hasFront : hasBack }

    public mutating func setHas(_ side: CardSide, _ value: Bool) {
        if side == .front { hasFront = value } else { hasBack = value }
    }

    public var hasImages: Bool { hasFront || hasBack }
}
