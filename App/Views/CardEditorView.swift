import CardLockerCore
import SwiftUI

/// Add or edit a card: name, type, front/back images or text, color, and keywords.
struct CardEditorView: View {
    let request: EditorRequest
    @Environment(CardStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private struct Slot {
        var image: UIImage?
        var changed = false
    }

    @State private var card: Card
    @State private var front = Slot()
    @State private var back = Slot()
    @State private var importSource: ImportSource?
    @State private var importSide: CardSide = .front
    @State private var newKeyword = ""
    @State private var errorMessage: String?
    @State private var loadedImages = false
    @FocusState private var titleFocused: Bool

    init(request: EditorRequest) {
        self.request = request
        switch request {
        case .newImageCard(let images):
            _card = State(initialValue: Card())
            _front = State(initialValue: Slot(image: images.first, changed: images.first != nil))
            _back = State(initialValue: Slot(image: images.dropFirst().first, changed: images.count > 1))
        case .newVirtualCard:
            _card = State(initialValue: Card(isVirtual: true, color: CardColor.allCases.randomElement()!.rawValue))
        case .edit(let card):
            _card = State(initialValue: card)
        }
    }

    private var isNew: Bool {
        if case .edit = request { false } else { true }
    }

    private var trimmedTitle: String { card.title.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSave: Bool {
        guard !trimmedTitle.isEmpty else { return false }
        return card.isVirtual
            ? !card.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            : front.image != nil || back.image != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Card name (e.g. Visa, Aetna, Costco)", text: $card.title)
                        .focused($titleFocused)
                        .textInputAutocapitalization(.words)
                    Picker("Type", selection: $card.isVirtual.animation()) {
                        Text("Image Card").tag(false)
                        Text("Virtual Card").tag(true)
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    if card.isVirtual {
                        Text("A virtual card holds only text, such as a membership number or Wi-Fi details.")
                    } else {
                        Text("Add a front, a back, or both.")
                    }
                }

                if card.isVirtual {
                    virtualSections
                } else {
                    imageSection(.front, slot: $front)
                    imageSection(.back, slot: $back)
                    Section("Notes") {
                        TextField("Optional", text: $card.text, axis: .vertical)
                            .lineLimit(2...8)
                    }
                }

                keywordSection
            }
            .navigationTitle(isNew ? "New Card" : "Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                }
            }
            .cardImporter(source: $importSource, maxCount: 1) { images in
                if let image = images.first { setSlot(importSide, Slot(image: image, changed: true)) }
            }
            .alert("Couldn't Save", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear {
                guard !loadedImages else { return }
                loadedImages = true
                if case .edit(let existing) = request, !existing.isVirtual {
                    front = Slot(image: store.image(for: existing, side: .front))
                    back = Slot(image: store.image(for: existing, side: .back))
                }
                if isNew { titleFocused = true }
            }
        }
        .interactiveDismissDisabled() // Cancel or Save; a stray swipe should not lose a scan
    }

    // MARK: Sections

    @ViewBuilder private var virtualSections: some View {
        Section("Card Information") {
            TextEditor(text: $card.text)
                .font(.body.monospaced())
                .frame(minHeight: 160)
                .autocorrectionDisabled()
        }
        Section("Color") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 14) {
                ForEach(CardColor.allCases) { color in
                    Button { card.color = color.rawValue } label: {
                        Circle()
                            .fill(color.gradient)
                            .frame(width: 36, height: 36)
                            .overlay {
                                if card.color == color.rawValue {
                                    Image(systemName: "checkmark").font(.headline).foregroundStyle(.white)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(color.rawValue.capitalized)
                    .accessibilityAddTraits(card.color == color.rawValue ? .isSelected : [])
                }
            }
            .padding(.vertical, 4)
        }
        Section("Preview") {
            CardView(card: card)
                .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        }
    }

    private func imageSection(_ side: CardSide, slot: Binding<Slot>) -> some View {
        Section(side.label) {
            if let image = slot.wrappedValue.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: 220)
                HStack {
                    sourceMenu(side, title: "Replace", systemImage: "arrow.triangle.2.circlepath")
                    Spacer()
                    Button("Rotate", systemImage: "rotate.right") {
                        slot.wrappedValue = Slot(image: ImageProcessing.rotatedClockwise(image), changed: true)
                    }
                    Spacer()
                    Button("Remove", systemImage: "trash", role: .destructive) {
                        slot.wrappedValue = Slot(image: nil, changed: true)
                    }
                }
                .labelStyle(.iconOnly)
                .font(.title3)
                .buttonStyle(.borderless)
            } else {
                sourceMenu(side, title: "Add \(side.label) Image", systemImage: "plus.circle")
            }
        }
    }

    private func sourceMenu(_ side: CardSide, title: String, systemImage: String) -> some View {
        Menu {
            Button("Scan with Camera", systemImage: "camera.viewfinder") { startImport(.camera, side) }
                .disabled(!DocumentScanner.isAvailable)
            Button("Choose from Photos", systemImage: "photo.on.rectangle") { startImport(.photos, side) }
            Button("Import from Files", systemImage: "folder") { startImport(.files, side) }
        } label: {
            Label(title, systemImage: systemImage)
        }
        .accessibilityLabel("\(title) for the \(side.label.lowercased())")
    }

    private var keywordSection: some View {
        Section {
            ForEach(store.keywords, id: \.self) { keyword in
                Button {
                    if let i = card.keywords.firstIndex(of: keyword) {
                        card.keywords.remove(at: i)
                    } else {
                        card.keywords.append(keyword)
                    }
                } label: {
                    HStack {
                        Label(keyword, systemImage: "tag")
                        Spacer()
                        if card.keywords.contains(keyword) {
                            Image(systemName: "checkmark").foregroundStyle(.tint)
                        }
                    }
                }
                .foregroundStyle(.primary)
                .accessibilityAddTraits(card.keywords.contains(keyword) ? .isSelected : [])
            }
            HStack {
                TextField("New keyword", text: $newKeyword)
                    .onSubmit(addKeyword)
                    .submitLabel(.done)
                Button("Add", action: addKeyword)
                    .disabled(Library.normalize(newKeyword).isEmpty)
            }
        } header: {
            Text("Keywords")
        } footer: {
            Text("Keywords let you filter your cards, e.g. credit, insurance, shopping.")
        }
    }

    // MARK: Actions

    private func startImport(_ source: ImportSource, _ side: CardSide) {
        importSide = side
        importSource = source
    }

    private func setSlot(_ side: CardSide, _ slot: Slot) {
        if side == .front { front = slot } else { back = slot }
    }

    private func addKeyword() {
        do {
            if let keyword = try store.addKeyword(newKeyword), !card.keywords.contains(keyword) {
                card.keywords.append(keyword)
            }
            newKeyword = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func edit(for slot: Slot, side: CardSide) -> CardStore.ImageEdit {
        if card.isVirtual { return card.has(side) ? .remove : .keep }
        guard slot.changed else { return .keep }
        return slot.image.map { .set($0) } ?? .remove
    }

    private func save() {
        var saved = card
        saved.title = trimmedTitle
        do {
            try store.save(saved, front: edit(for: front, side: .front), back: edit(for: back, side: .back))
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
