import CardLockerCore
import SwiftUI

enum EditorRequest: Identifiable {
    /// A new image card, starting with the images just imported (front, then back).
    case newImageCard([UIImage])
    case newVirtualCard
    case edit(Card)

    var id: String {
        switch self {
        case .newImageCard: "new-image"
        case .newVirtualCard: "new-virtual"
        case .edit(let card): card.id.uuidString
        }
    }
}

/// The main screen: cards stacked like Wallet, filtered by keyword.
struct WalletView: View {
    @Environment(AppModel.self) private var model
    @Environment(CardStore.self) private var store
    @State private var path: [UUID] = []
    @State private var selectedKeywords: Set<String> = []
    @State private var matchAll = false
    @State private var importSource: ImportSource?
    @State private var editor: EditorRequest?
    @State private var showSettings = false
    @State private var showKeywords = false

    private var filteredCards: [Card] {
        store.library.filtered(by: selectedKeywords, matchAll: matchAll)
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 16) {
                    if !store.keywords.isEmpty {
                        KeywordFilterBar(keywords: store.keywords, selected: $selectedKeywords, matchAll: $matchAll) {
                            showKeywords = true
                        }
                    }
                    if store.cards.isEmpty {
                        ContentUnavailableView {
                            Label("No Cards", systemImage: "wallet.pass")
                        } description: {
                            Text("Tap + to scan a card with the camera, import pictures from Photos, images or PDFs from Files, or add a virtual card.")
                        }
                        .padding(.top, 60)
                    } else if filteredCards.isEmpty {
                        ContentUnavailableView {
                            Label("No Matching Cards", systemImage: "tag.slash")
                        } description: {
                            Text("No card has \(matchAll ? "all" : "any") of the selected keywords.")
                        } actions: {
                            Button("Show All Cards") { selectedKeywords.removeAll() }
                        }
                        .padding(.top, 40)
                    } else {
                        CardStack(cards: filteredCards) { path.append($0.id) }
                            .padding(.horizontal)
                    }
                }
                .padding(.bottom, 24)
            }
            .navigationTitle("Cards")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Settings", systemImage: "gearshape") { showSettings = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    addMenu
                }
            }
            .navigationDestination(for: UUID.self) { id in
                CardDetailView(cardID: id)
            }
        }
        .cardImporter(source: $importSource, maxCount: 2) { images in
            // wait for the picker to finish dismissing before presenting the editor
            Task {
                try? await Task.sleep(for: .milliseconds(450))
                editor = .newImageCard(images)
            }
        }
        .sheet(item: $editor) { request in
            CardEditorView(request: request)
                .environment(store)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environment(store)
        }
        .sheet(isPresented: $showKeywords) {
            NavigationStack {
                KeywordsView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showKeywords = false }
                        }
                    }
            }
            .environment(store)
        }
        .onChange(of: store.keywords) { _, keywords in
            selectedKeywords.formIntersection(keywords)
        }
        #if DEBUG
        .onAppear(perform: applyDemoArguments)
        #endif
        .alert("Unlock with \(Biometrics.name)?", isPresented: $model.offerBiometrics) {
            Button("Use \(Biometrics.name)") { try? model.setBiometrics(enabled: true) }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("You can still use your PIN, and change this later in Settings.")
        }
    }

    private var addMenu: some View {
        Menu {
            Button("Scan with Camera", systemImage: "camera.viewfinder") { importSource = .camera }
                .disabled(!DocumentScanner.isAvailable)
            Button("Choose from Photos", systemImage: "photo.on.rectangle") { importSource = .photos }
            Button("Import from Files", systemImage: "folder") { importSource = .files }
            Divider()
            Button("New Virtual Card", systemImage: "text.alignleft") { editor = .newVirtualCard }
        } label: {
            Label("Add Card", systemImage: "plus")
        }
    }
}

/// Cards overlapping so each shows its top strip, the last one in full, as in Wallet.
struct CardStack: View {
    let cards: [Card]
    let onSelect: (Card) -> Void
    @State private var width: CGFloat = 0

    /// How much of each covered card stays visible.
    private let visibleStrip: CGFloat = 70

    private var overlap: CGFloat {
        let height = width / CardView.aspectRatio
        return max(0, height - visibleStrip)
    }

    var body: some View {
        VStack(spacing: -overlap) {
            ForEach(cards) { card in
                Button { onSelect(card) } label: {
                    CardView(card: card)
                }
                .buttonStyle(CardPressStyle())
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? -6 : 0)
            .animation(.spring(duration: 0.25), value: configuration.isPressed)
    }
}

struct KeywordFilterBar: View {
    let keywords: [String]
    @Binding var selected: Set<String>
    @Binding var matchAll: Bool
    let onManage: () -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Picker("Show cards with", selection: $matchAll) {
                        Text("Any Selected Keyword").tag(false)
                        Text("All Selected Keywords").tag(true)
                    }
                    Divider()
                    Button("Manage Keywords…", systemImage: "tag") { onManage() }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle\(selected.isEmpty ? "" : ".fill")")
                        .font(.title2)
                }
                .accessibilityLabel("Filter options")

                Button { selected.removeAll() } label: {
                    KeywordChip(keyword: "All", isSelected: selected.isEmpty)
                }
                ForEach(keywords, id: \.self) { keyword in
                    Button {
                        if selected.contains(keyword) { selected.remove(keyword) } else { selected.insert(keyword) }
                    } label: {
                        KeywordChip(keyword: keyword, isSelected: selected.contains(keyword))
                    }
                    .accessibilityAddTraits(selected.contains(keyword) ? .isSelected : [])
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal)
        }
    }
}

#if DEBUG
extension WalletView {
    /// See DemoData.swift: `-demoSelect <keyword>`, `-demoOpen <card title>`, `-demoSheet editor|virtual|settings|keywords`.
    private func applyDemoArguments() {
        let args = UserDefaults.standard
        if let keyword = args.string(forKey: "demoSelect") { selectedKeywords = [keyword] }
        if let title = args.string(forKey: "demoOpen"), let card = store.cards.first(where: { $0.title == title }) {
            path = [card.id]
        }
        switch args.string(forKey: "demoSheet") {
        case "editor": if let card = store.cards.first(where: { !$0.isVirtual }) { editor = .edit(card) }
        case "virtual": editor = .newVirtualCard
        case "settings": showSettings = true
        case "keywords": showKeywords = true
        default: break
        }
    }
}
#endif
