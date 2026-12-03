import SwiftUI

@main
struct CardLockerApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}

/// Switches between setup, the lock screen and the wallet, and locks whenever the app leaves the screen.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch model.phase {
            case .setup:
                SetupView()
            case .locked:
                LockView()
            case .unlocked:
                if let store = model.store {
                    WalletView()
                        .environment(store)
                }
            }
            // Hide the cards while the app switcher or a system prompt is showing.
            if scenePhase != .active && model.phase == .unlocked {
                PrivacyCover()
            }
        }
        #if DEBUG
        .task { await model.runDemoIfRequested() }
        #endif
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: model.lock()
            case .active: Task { await model.autoBiometricIfNeeded() }
            default: break
            }
        }
    }
}

struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThickMaterial)
            Image(systemName: "lock.fill")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
        }
        .ignoresSafeArea()
    }
}
