import CardLockerCore
import SwiftUI

/// Six dots and a number keypad. Calls `onComplete` with the PIN when the sixth digit is typed,
/// then clears itself. Bump `errorCount` to shake the dots.
struct PinPad: View {
    let title: String
    var message: String?
    var isError = false
    var disabled = false
    var errorCount = 0
    var biometric: (name: String, symbol: String)?
    var onBiometric: (() -> Void)?
    let onComplete: (String) -> Void

    @State private var digits = ""
    @State private var shake: CGFloat = 0

    var body: some View {
        VStack(spacing: 28) {
            VStack(spacing: 14) {
                Text(title)
                    .font(.title3.weight(.semibold))
                HStack(spacing: 18) {
                    ForEach(0..<Vault.pinLength, id: \.self) { i in
                        Circle()
                            .strokeBorder(Color.primary.opacity(0.6), lineWidth: 1.5)
                            .background(Circle().fill(i < digits.count ? Color.primary : .clear))
                            .frame(width: 14, height: 14)
                    }
                }
                .modifier(ShakeEffect(animatableData: shake))
                .accessibilityElement()
                .accessibilityLabel("\(digits.count) of \(Vault.pinLength) digits entered")
                Text(message ?? " ")
                    .font(.footnote)
                    .foregroundStyle(isError ? Color.red : .secondary)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 36, alignment: .top)
                    .padding(.horizontal)
            }

            Grid(horizontalSpacing: 26, verticalSpacing: 16) {
                ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
                    GridRow {
                        ForEach(row, id: \.self) { key($0) }
                    }
                }
                GridRow {
                    if let biometric, let onBiometric {
                        Button(action: onBiometric) {
                            Image(systemName: biometric.symbol)
                                .font(.system(size: 30))
                                .frame(width: 78, height: 78)
                        }
                        .accessibilityLabel("Unlock with \(biometric.name)")
                    } else {
                        Color.clear.frame(width: 78, height: 78)
                    }
                    key("0")
                    Button {
                        if !digits.isEmpty { digits.removeLast() }
                    } label: {
                        Image(systemName: "delete.left")
                            .font(.system(size: 24))
                            .frame(width: 78, height: 78)
                    }
                    .accessibilityLabel("Delete")
                    .disabled(digits.isEmpty)
                }
            }
            .disabled(disabled)
            .opacity(disabled ? 0.5 : 1)
            .tint(.primary)
        }
        .sensoryFeedback(.error, trigger: errorCount)
        .onChange(of: errorCount) {
            digits = ""
            withAnimation(.linear(duration: 0.4)) { shake += 1 }
        }
    }

    private func key(_ digit: String) -> some View {
        Button {
            guard digits.count < Vault.pinLength else { return }
            digits.append(digit)
            if digits.count == Vault.pinLength {
                let pin = digits
                // let the last dot fill before handing off
                Task {
                    try? await Task.sleep(for: .milliseconds(120))
                    digits = ""
                    onComplete(pin)
                }
            }
        } label: {
            Text(digit)
                .font(.system(size: 32, weight: .regular, design: .rounded))
                .frame(width: 78, height: 78)
                .background(Circle().fill(Color(.secondarySystemFill)))
        }
        .buttonStyle(.plain)
    }
}

struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatableData * .pi * 4), y: 0))
    }
}

struct LockHeader: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "lock.rectangle.stack.fill")
                .font(.system(size: 46))
                .foregroundStyle(.tint)
            Text("Card Locker")
                .font(.largeTitle.bold())
        }
    }
}

// MARK: - First run

struct SetupView: View {
    @Environment(AppModel.self) private var model
    @State private var firstPin: String?
    @State private var message: String? = "Your PIN unlocks your cards. It can't be recovered if you forget it."
    @State private var isError = false
    @State private var errorCount = 0
    @State private var working = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer(minLength: 0)
            LockHeader()
            PinPad(title: firstPin == nil ? "Create a 6-digit PIN" : "Confirm your PIN",
                   message: message, isError: isError, disabled: working, errorCount: errorCount) { pin in
                submit(pin)
            }
            Spacer(minLength: 0)
        }
        .padding()
    }

    private func submit(_ pin: String) {
        guard let first = firstPin else {
            firstPin = pin
            message = "Enter the same PIN again."
            isError = false
            return
        }
        guard pin == first else {
            firstPin = nil
            message = "The PINs didn't match. Start again."
            isError = true
            errorCount += 1
            return
        }
        working = true
        message = "Setting up…"
        Task {
            do {
                try await model.setUp(pin: pin)
            } catch {
                firstPin = nil
                message = error.localizedDescription
                isError = true
                working = false
            }
        }
    }
}

// MARK: - Lock screen

struct LockView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var message: String?
    @State private var errorCount = 0
    @State private var lockedUntil: Date?
    @State private var confirmErase = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let lockedOut = (lockedUntil ?? .distantPast) > context.date
            VStack(spacing: 32) {
                Spacer(minLength: 0)
                LockHeader()
                PinPad(title: "Enter PIN",
                       message: lockedOut ? lockoutText(until: lockedUntil!, now: context.date) : (message ?? model.lockMessage),
                       isError: lockedOut || message != nil,
                       disabled: lockedOut || model.isAuthenticating,
                       errorCount: errorCount,
                       biometric: model.biometricsEnabled ? (Biometrics.name, Biometrics.symbol) : nil,
                       onBiometric: { Task { await model.unlockWithBiometrics() } }) { pin in
                    submit(pin)
                }
                Spacer(minLength: 0)
                Button("Forgot PIN?") { confirmErase = true }
                    .font(.footnote)
                Text("Version \(AppVersion.short)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding()
        }
        .onAppear {
            lockedUntil = try? model.vault.readHeader().lockedUntil
            if scenePhase == .active { Task { await model.autoBiometricIfNeeded() } }
        }
        .confirmationDialog("Erase all cards?", isPresented: $confirmErase, titleVisibility: .visible) {
            Button("Erase All Cards and PIN", role: .destructive) { try? model.eraseEverything() }
        } message: {
            Text("Your cards are encrypted with your PIN and can't be recovered without it\(model.biometricsEnabled ? " or \(Biometrics.name)" : ""). Erasing deletes every card so you can start over. This can't be undone.")
        }
    }

    private func lockoutText(until: Date, now: Date) -> String {
        let seconds = Int(until.timeIntervalSince(now).rounded(.up))
        let wait = seconds >= 60 ? "\(Int((Double(seconds) / 60).rounded(.up))) min" : "\(seconds) s"
        return "Too many wrong PINs. Try again in \(wait)."
    }

    private func submit(_ pin: String) {
        Task {
            do {
                try await model.unlock(pin: pin)
            } catch VaultError.lockedOut(let until) {
                lockedUntil = until
                message = nil
                errorCount += 1
            } catch VaultError.wrongPin {
                message = "Wrong PIN. Try again."
                errorCount += 1
            } catch {
                message = error.localizedDescription
                errorCount += 1
            }
        }
    }
}

// MARK: - Change PIN

struct ChangePinView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    private enum Step { case current, new, confirm }
    @State private var step = Step.current
    @State private var currentPin = ""
    @State private var newPin = ""
    @State private var message: String?
    @State private var isError = false
    @State private var errorCount = 0
    @State private var working = false

    var body: some View {
        VStack {
            Spacer(minLength: 0)
            PinPad(title: title, message: message, isError: isError, disabled: working, errorCount: errorCount) { pin in
                submit(pin)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .navigationTitle("Change PIN")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var title: String {
        switch step {
        case .current: "Enter your current PIN"
        case .new: "Enter a new PIN"
        case .confirm: "Confirm the new PIN"
        }
    }

    private func fail(_ text: String) {
        message = text
        isError = true
        errorCount += 1
    }

    private func submit(_ pin: String) {
        switch step {
        case .current:
            working = true
            Task {
                defer { working = false }
                do {
                    try await model.verify(pin: pin)
                    currentPin = pin
                    message = nil
                    step = .new
                } catch VaultError.lockedOut {
                    fail("Too many wrong PINs. Try again later.")
                } catch {
                    fail(error.localizedDescription)
                }
            }
        case .new:
            newPin = pin
            message = nil
            step = .confirm
        case .confirm:
            guard pin == newPin else {
                step = .new
                fail("The PINs didn't match. Enter a new PIN again.")
                return
            }
            working = true
            message = "Saving…"
            isError = false
            Task {
                do {
                    try await model.changePin(from: currentPin, to: newPin)
                    dismiss()
                } catch {
                    working = false
                    step = .current
                    fail(error.localizedDescription)
                }
            }
        }
    }
}
