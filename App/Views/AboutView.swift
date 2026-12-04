import SwiftUI

/// Settings › About: version, license and where the source lives.
struct AboutView: View {
    @State private var showingLicense = false

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "lock.rectangle.stack.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                    Text("Card Locker")
                        .font(.title2.bold())
                    Text("Version \(AppVersion.full)")
                        .foregroundStyle(.secondary)
                    Text("Pictures of your cards, encrypted on your iPhone behind a PIN or Face ID.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section {
                Link(destination: AppInfo.repository) {
                    Label("Source Code on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                Link(destination: AppInfo.privacyPolicy) {
                    Label("Privacy Policy", systemImage: "hand.raised")
                }
            } footer: {
                Text(AppInfo.repository.absoluteString)
            }

            Section {
                LabeledContent("License", value: "MIT")
                Button {
                    showingLicense = true
                } label: {
                    Label("View License", systemImage: "doc.text")
                }
            } header: {
                Text("License")
            } footer: {
                Text("Card Locker is free, open-source software. \(AppInfo.copyright).")
            }

            Section {
                Text("Card Locker collects no data. Your cards never leave this iPhone except in your own device backups, and the app makes no network connections.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Privacy")
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingLicense) {
            NavigationStack {
                ScrollView {
                    Text(AppInfo.licenseText)
                        .font(.footnote.monospaced())
                        .textSelection(.enabled)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .navigationTitle("MIT License")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showingLicense = false }
                    }
                }
            }
        }
    }
}

/// Facts about the app shown in About. Keep `licenseText` identical to LICENSE at the repo root.
enum AppInfo {
    static let repository = URL(string: "https://github.com/dmetzger57/card-locker")!
    static let privacyPolicy = URL(string: "https://dmetzger57.github.io/card-locker/privacy.html")!
    static let copyright = "© 2026 Dennis Metzger"

    static let licenseText = """
        MIT License

        Copyright (c) 2026 Dennis Metzger

        Permission is hereby granted, free of charge, to any person obtaining a copy \
        of this software and associated documentation files (the "Software"), to deal \
        in the Software without restriction, including without limitation the rights \
        to use, copy, modify, merge, publish, distribute, sublicense, and/or sell \
        copies of the Software, and to permit persons to whom the Software is \
        furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all \
        copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR \
        IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, \
        FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE \
        AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER \
        LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, \
        OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE \
        SOFTWARE.
        """
}
