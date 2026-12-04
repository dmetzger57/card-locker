import CardLockerCore
import SwiftUI

/// Add, rename and delete keywords. Renaming or deleting changes every card that uses the keyword.
struct KeywordsView: View {
    @Environment(CardStore.self) private var store
    @State private var adding = false
    @State private var renaming: String?
    @State private var text = ""
    @State private var deleting: String?
    @State private var errorMessage: String?

    var body: some View {
        List {
            if store.keywords.isEmpty {
                ContentUnavailableView {
                    Label("No Keywords", systemImage: "tag")
                } description: {
                    Text("Keywords group your cards, e.g. credit, insurance, shopping. Tap + to add one.")
                }
            }
            ForEach(store.keywords, id: \.self) { keyword in
                Button {
                    text = keyword
                    renaming = keyword
                } label: {
                    HStack {
                        Label(keyword, systemImage: "tag")
                        Spacer()
                        let count = store.library.usageCount(of: keyword)
                        Text(count == 1 ? "1 card" : "\(count) cards")
                            .foregroundStyle(.secondary)
                    }
                }
                .foregroundStyle(.primary)
                .swipeActions {
                    Button("Delete", systemImage: "trash") { deleting = keyword }
                        .tint(.red)
                    Button("Rename", systemImage: "pencil") {
                        text = keyword
                        renaming = keyword
                    }
                }
                .accessibilityHint("Renames the keyword")
            }
        }
        .navigationTitle("Keywords")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add Keyword", systemImage: "plus") {
                    text = ""
                    adding = true
                }
            }
        }
        .alert("New Keyword", isPresented: $adding) {
            TextField("Keyword", text: $text)
            Button("Cancel", role: .cancel) {}
            Button("Add") { perform { try store.addKeyword(text) } }
        }
        .alert("Rename Keyword", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } }), presenting: renaming) { keyword in
            TextField("Keyword", text: $text)
            Button("Cancel", role: .cancel) {}
            Button("Rename") { perform { try store.renameKeyword(keyword, to: text) } }
        } message: { keyword in
            Text("Cards tagged “\(keyword)” are updated. Renaming to an existing keyword merges the two.")
        }
        .confirmationDialog("Delete “\(deleting ?? "")”?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { keyword in
            Button("Delete Keyword", role: .destructive) { perform { try store.deleteKeyword(keyword) } }
        } message: { keyword in
            let count = store.library.usageCount(of: keyword)
            Text(count == 0 ? "No cards use this keyword." : "It will be removed from \(count == 1 ? "1 card" : "\(count) cards"). The cards are kept.")
        }
        .alert("Couldn't Save", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func perform(_ change: () throws -> Void) {
        do { try change() } catch { errorMessage = error.localizedDescription }
    }
}

/// Drag to change the order of the card stack.
struct ReorderCardsView: View {
    @Environment(CardStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.cards) { card in
                    HStack(spacing: 12) {
                        CardView(card: card)
                            .frame(width: 64)
                        Text(card.title)
                    }
                }
                .onMove { source, destination in
                    try? store.moveCards(fromOffsets: source, toOffset: destination)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Reorder Cards")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(CardStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirmErase = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Security") {
                    if model.biometricsAvailable || model.biometricsEnabled {
                        Toggle(isOn: Binding(get: { model.biometricsEnabled }, set: { enabled in
                            do { try model.setBiometrics(enabled: enabled) } catch { errorMessage = error.localizedDescription }
                        })) {
                            Label("Unlock with \(Biometrics.name)", systemImage: Biometrics.symbol)
                        }
                    }
                    NavigationLink {
                        ChangePinView()
                    } label: {
                        Label("Change PIN", systemImage: "lock.rotation")
                    }
                    Button {
                        dismiss()
                        model.lock()
                    } label: {
                        Label("Lock Now", systemImage: "lock")
                    }
                }

                Section("Cards") {
                    NavigationLink {
                        KeywordsView()
                    } label: {
                        LabeledContent {
                            Text("\(store.keywords.count)")
                        } label: {
                            Label("Keywords", systemImage: "tag")
                        }
                    }
                    NavigationLink {
                        ReorderCardsView()
                    } label: {
                        Label("Reorder Cards", systemImage: "arrow.up.arrow.down")
                    }
                    .disabled(store.cards.count < 2)
                }

                Section {
                    LabeledContent("Cards", value: "\(store.cards.count)")
                    LabeledContent("Location", value: "Documents/card-locker")
                    LabeledContent("Encryption", value: "AES-256-GCM")
                } header: {
                    Text("Storage")
                } footer: {
                    Text("Every card, image and the PIN check are encrypted on this iPhone. The app locks whenever it leaves the screen.")
                }

                Section {
                    Button("Erase All Cards and PIN", role: .destructive) { confirmErase = true }
                }

                Section {
                    NavigationLink {
                        AboutView()
                    } label: {
                        LabeledContent {
                            Text(AppVersion.full)
                        } label: {
                            Label("About Card Locker", systemImage: "info.circle")
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Erase everything?", isPresented: $confirmErase, titleVisibility: .visible) {
                Button("Erase All Cards and PIN", role: .destructive) {
                    do { try model.eraseEverything() } catch { errorMessage = error.localizedDescription }
                }
            } message: {
                Text("Deletes every card and image from this iPhone. This can't be undone.")
            }
            .alert("Something Went Wrong", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }
}
