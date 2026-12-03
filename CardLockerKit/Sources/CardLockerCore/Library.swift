import Foundation

/// Everything except the images: the cards (in display order) and the keyword list.
/// Stored encrypted as `library.enc`.
public struct Library: Codable, Equatable, Sendable {
    public var version: Int = 1
    public var cards: [Card] = []
    /// Every keyword the user has defined, sorted case-insensitively. Cards may only use these.
    public var keywords: [String] = []

    public init(cards: [Card] = [], keywords: [String] = []) {
        self.cards = cards
        self.keywords = keywords
    }

    // MARK: Cards

    public func card(id: UUID) -> Card? { cards.first { $0.id == id } }

    /// Replaces the card with the same id, or adds a new card at the top. Keywords the card uses
    /// that the library doesn't know yet are added to the library.
    public mutating func upsert(_ card: Card) {
        var card = card
        card.keywords = card.keywords.compactMap { addKeyword($0) }.uniqued().sorted(by: Self.order)
        if let i = cards.firstIndex(where: { $0.id == card.id }) {
            cards[i] = card
        } else {
            cards.insert(card, at: 0)
        }
    }

    public mutating func removeCard(id: UUID) {
        cards.removeAll { $0.id == id }
    }

    public mutating func moveCards(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.sorted().map { cards[$0] }
        let before = source.filter { $0 < destination }.count
        for i in source.sorted(by: >) { cards.remove(at: i) }
        cards.insert(contentsOf: moving, at: destination - before)
    }

    /// Cards carrying the selected keywords: any of them, or all of them when `matchAll`.
    /// No selection means every card.
    public func filtered(by selected: Set<String>, matchAll: Bool = false) -> [Card] {
        guard !selected.isEmpty else { return cards }
        return cards.filter { card in
            let mine = Set(card.keywords)
            return matchAll ? selected.isSubset(of: mine) : !selected.isDisjoint(with: mine)
        }
    }

    // MARK: Keywords

    /// Trims a keyword and collapses inner runs of whitespace to one space.
    public static func normalize(_ keyword: String) -> String {
        keyword.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func order(_ a: String, _ b: String) -> Bool {
        a.localizedCaseInsensitiveCompare(b) == .orderedAscending
    }

    /// The existing keyword equal to `keyword` ignoring case, if any.
    public func existingKeyword(_ keyword: String) -> String? {
        let k = Self.normalize(keyword)
        return keywords.first { $0.caseInsensitiveCompare(k) == .orderedSame }
    }

    /// Adds a keyword and returns it, or returns the existing one that matches ignoring case.
    /// Returns nil for a blank keyword.
    @discardableResult
    public mutating func addKeyword(_ keyword: String) -> String? {
        let k = Self.normalize(keyword)
        guard !k.isEmpty else { return nil }
        if let existing = existingKeyword(k) { return existing }
        keywords.append(k)
        keywords.sort(by: Self.order)
        return k
    }

    /// Renames a keyword on every card. Renaming onto another existing keyword merges the two.
    /// Returns the resulting keyword, or nil when `old` doesn't exist or `new` is blank.
    @discardableResult
    public mutating func renameKeyword(_ old: String, to new: String) -> String? {
        let n = Self.normalize(new)
        guard !n.isEmpty, keywords.contains(old) else { return nil }
        let target = keywords.first { $0 != old && $0.caseInsensitiveCompare(n) == .orderedSame } ?? n
        keywords.removeAll { $0 == old }
        if !keywords.contains(target) { keywords.append(target) }
        keywords.sort(by: Self.order)
        for i in cards.indices where cards[i].keywords.contains(old) {
            cards[i].keywords = cards[i].keywords.map { $0 == old ? target : $0 }.uniqued().sorted(by: Self.order)
        }
        return target
    }

    /// Deletes a keyword and removes it from every card.
    public mutating func deleteKeyword(_ keyword: String) {
        keywords.removeAll { $0 == keyword }
        for i in cards.indices { cards[i].keywords.removeAll { $0 == keyword } }
    }

    public func usageCount(of keyword: String) -> Int {
        cards.filter { $0.keywords.contains(keyword) }.count
    }
}

extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
