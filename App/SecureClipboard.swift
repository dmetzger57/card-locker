import UIKit
import UniformTypeIdentifiers

/// Copies for this device only (no Universal Clipboard) and clears the clipboard after two minutes.
@MainActor
enum SecureClipboard {
    /// True during our own write. `UIPasteboard.changedNotification` is posted before `setItems` returns,
    /// so an observer that calls `copy` must check this or it recurses.
    private(set) static var isWriting = false

    static func copy(_ text: String) {
        isWriting = true
        defer { isWriting = false }
        UIPasteboard.general.setItems([[UTType.plainText.identifier: text]],
                                      options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
    }
}
