import CardLockerCore
import Foundation
import Observation
import UIKit

/// The unlocked card library. Every change is written (encrypted) straight away.
@MainActor @Observable
final class CardStore {
    enum ImageEdit {
        case keep
        case set(UIImage)
        case remove
    }

    private(set) var library: Library
    @ObservationIgnored private let storage: EncryptedStore
    @ObservationIgnored private let images = NSCache<NSString, UIImage>()

    init(storage: EncryptedStore) throws {
        self.storage = storage
        library = try storage.loadLibrary()
    }

    var cards: [Card] { library.cards }
    var keywords: [String] { library.keywords }

    func card(id: UUID) -> Card? { library.card(id: id) }

    /// The decrypted image for one side, or nil when the card doesn't have that side.
    func image(for card: Card, side: CardSide) -> UIImage? {
        guard card.has(side) else { return nil }
        let key = "\(card.id.uuidString)-\(side.rawValue)-\(card.modified.timeIntervalSinceReferenceDate)" as NSString
        if let cached = images.object(forKey: key) { return cached }
        guard let data = try? storage.readImage(card: card.id, side: side), let image = UIImage(data: data) else { return nil }
        images.setObject(image, forKey: key)
        return image
    }

    // MARK: Changes

    private func update(_ change: (inout Library) -> Void) throws {
        var copy = library
        change(&copy)
        try storage.save(copy)
        library = copy
    }

    /// Adds or updates a card, writing or removing its images.
    func save(_ card: Card, front: ImageEdit, back: ImageEdit) throws {
        var card = card
        card.modified = Date()
        try apply(front, side: .front, to: &card)
        try apply(back, side: .back, to: &card)
        try update { $0.upsert(card) }
    }

    private func apply(_ edit: ImageEdit, side: CardSide, to card: inout Card) throws {
        switch edit {
        case .keep:
            break
        case .set(let image):
            guard let data = ImageProcessing.jpegData(image) else { throw CocoaError(.fileWriteUnknown) }
            try storage.writeImage(data, card: card.id, side: side)
            card.setHas(side, true)
        case .remove:
            try storage.deleteImage(card: card.id, side: side)
            card.setHas(side, false)
        }
    }

    func delete(_ card: Card) throws {
        try update { $0.removeCard(id: card.id) }
        for side in CardSide.allCases { try? storage.deleteImage(card: card.id, side: side) }
    }

    func moveCards(fromOffsets source: IndexSet, toOffset destination: Int) throws {
        try update { $0.moveCards(fromOffsets: source, toOffset: destination) }
    }

    @discardableResult
    func addKeyword(_ keyword: String) throws -> String? {
        var added: String?
        try update { added = $0.addKeyword(keyword) }
        return added
    }

    func renameKeyword(_ old: String, to new: String) throws {
        try update { $0.renameKeyword(old, to: new) }
    }

    func deleteKeyword(_ keyword: String) throws {
        try update { $0.deleteKeyword(keyword) }
    }
}
