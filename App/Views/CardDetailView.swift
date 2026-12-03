import CardLockerCore
import SwiftUI
import UniformTypeIdentifiers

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

    /// Copies for this device only (no Handoff) and clears the clipboard after two minutes.
    private func copySecurely(_ text: String) {
        UIPasteboard.general.setItems([[UTType.plainText.identifier: text]],
                                      options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(120)])
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }
}

/// One side on black, pinch to zoom, for showing to a cashier or scanner.
struct FullScreenImageView: View {
    let image: UIImage?
    let title: String
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(scale * pinch)
                        .gesture(
                            MagnifyGesture()
                                .updating($pinch) { value, state, _ in state = value.magnification }
                                .onEnded { value in scale = min(max(scale * value.magnification, 1), 5) }
                        )
                        .onTapGesture(count: 2) { withAnimation { scale = scale > 1 ? 1 : 2.5 } }
                        .accessibilityLabel(title)
                }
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
}
