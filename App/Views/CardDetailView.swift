import CardLockerCore
import SwiftUI
import VisionKit

struct CardDetailView: View {
    let cardID: UUID
    @Environment(CardStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showingBack = false
    @State private var editing = false
    @State private var confirmDelete = false
    @State private var fullScreen: CardSide?
    @State private var copied = false
    @State private var errorMessage: String?

    var body: some View {
        if let card = store.card(id: cardID) {
            content(card)
        } else {
            ContentUnavailableView("Card Deleted", systemImage: "trash")
        }
    }

    private func content(_ card: Card) -> some View {
        let canFlip = !card.isVirtual && card.hasFront && card.hasBack
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                FlipCardView(card: card, showingBack: showingBack)
                    .onTapGesture {
                        if canFlip {
                            withAnimation(.spring(duration: 0.6)) { showingBack.toggle() }
                        } else if card.hasImages && !card.isVirtual {
                            fullScreen = card.hasFront ? .front : .back
                        }
                    }
                    .accessibilityAction(named: "Flip") { if canFlip { showingBack.toggle() } }

                if canFlip {
                    Picker("Side", selection: $showingBack.animation(.spring(duration: 0.6))) {
                        Text("Front").tag(false)
                        Text("Back").tag(true)
                    }
                    .pickerStyle(.segmented)
                }

                if card.hasImages && !card.isVirtual {
                    Button {
                        fullScreen = canFlip ? (showingBack ? .back : .front) : (card.hasFront ? .front : .back)
                    } label: {
                        Label("Show Full Screen", systemImage: "arrow.up.left.and.arrow.down.right")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    if ImageAnalyzer.isSupported {
                        Text("Open full screen to select and copy the text on the card.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                if !card.text.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(card.isVirtual ? "Card Information" : "Notes")
                                .font(.headline)
                            Spacer()
                            Button(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc") {
                                copySecurely(card.text)
                            }
                            .font(.subheadline)
                        }
                        Text(card.text)
                            .font(.body.monospaced())
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
                    }
                }

                if !card.keywords.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Keywords").font(.headline)
                        FlowLayout {
                            ForEach(card.keywords, id: \.self) { KeywordChip(keyword: $0) }
                        }
                    }
                }

                Text("Added \(card.created.formatted(date: .abbreviated, time: .shortened)) · Updated \(card.modified.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button("Delete Card", systemImage: "trash", role: .destructive) { confirmDelete = true }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding()
        }
        .navigationTitle(card.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Edit") { editing = true }
        }
        .sheet(isPresented: $editing) {
            CardEditorView(request: .edit(card))
                .environment(store)
        }
        .fullScreenCover(item: $fullScreen) { side in
            FullScreenImageView(image: store.image(for: card, side: side), title: "\(card.title) – \(side.label)")
        }
        .confirmationDialog("Delete “\(card.title)”?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Card", role: .destructive) {
                do {
                    try store.delete(card)
                    dismiss()
                } catch {
                    errorMessage = error.localizedDescription
                }
            }
        } message: {
            Text("The card and its images are removed from this iPhone.")
        }
        .alert("Couldn't Delete", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func copySecurely(_ text: String) {
        SecureClipboard.copy(text)
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }
}

/// One side on black, for showing to a cashier or scanner: pinch to zoom, touch and hold text to select it.
struct FullScreenImageView: View {
    let image: UIImage?
    let title: String
    @Environment(\.dismiss) private var dismiss
    @State private var liveText = LiveTextState()
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if let image {
                    LiveTextImageView(image: image, label: title, state: liveText)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if image != nil { copyBar }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    @ViewBuilder private var copyBar: some View {
        VStack(spacing: 10) {
            switch liveText.phase {
            case .reading:
                Text("Looking for text…")
            case .noText:
                Text("No text found on this side.")
            case .unavailable:
                EmptyView()
            case .ready:
                let selection = liveText.selectedText
                Text("Touch and hold text to select it.")
                Button(copied ? "Copied" : selection.isEmpty ? "Copy All Text" : "Copy Selected Text",
                       systemImage: copied ? "checkmark" : "doc.on.doc") {
                    SecureClipboard.copy(selection.isEmpty ? liveText.allText : selection)
                    copied = true
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        copied = false
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .font(.subheadline)
        .foregroundStyle(.white)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(.black)
    }
}
