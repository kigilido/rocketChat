//
//  PhoneAuthView.swift
//  RocketChat
//
//  Phone number → 6-digit passcode → anonymous account.
//

import SwiftUI

struct PhoneAuthView: View {
    @Environment(AuthService.self) private var auth

    @State private var phone: String = ""
    @State private var code: String = ""
    @FocusState private var phoneFocused: Bool
    @FocusState private var codeFocused: Bool

    private var awaitingCode: Bool {
        if case .awaitingCode = auth.phase { return true }
        return false
    }

    /// Prefer the backend's redacted echo so the screen never re-prints the
    /// full number the user just typed.
    private var codeDestination: String {
        if let masked = auth.maskedPhone { return masked }
        if case let .awaitingCode(phone) = auth.phase { return phone }
        return "your phone"
    }

    var body: some View {
        ZStack {
            Theme.backgroundGradient.ignoresSafeArea()
            ScannerBackdrop()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                header

                if awaitingCode {
                    codeEntry
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                } else {
                    phoneEntry
                        .transition(.asymmetric(
                            insertion: .move(edge: .leading).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                }

                Spacer(minLength: 0)

                footer
            }
            .padding(.horizontal, 28)
        }
        .preferredColorScheme(.dark)
        .animation(.spring(duration: 0.4), value: awaitingCode)
        .onAppear { phoneFocused = true }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Theme.accentSoft)
                    .frame(width: 78, height: 78)
                Image(systemName: awaitingCode ? "lock.shield.fill" : "viewfinder")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Theme.accentGradient)
                    .contentTransition(.symbolEffect(.replace))
            }

            Text(awaitingCode ? "Enter your code" : "Welcome to Rocket Chat")
                .font(.title.bold())
                .foregroundStyle(Theme.textPrimary)

            Text(awaitingCode
                 ? "We texted a 6-digit code to \(codeDestination)."
                 : "Your number verifies you're real. Nobody ever sees it — you chat under an anonymous handle.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 34)
    }

    // MARK: - Phone entry

    private var phoneEntry: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "phone.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.textTertiary)

                TextField("", text: $phone, prompt: Text("+1 555 000 1234").foregroundStyle(Theme.textTertiary))
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                    .focused($phoneFocused)
                    .submitLabel(.send)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(phoneFocused ? Theme.accent.opacity(0.6) : .clear, lineWidth: 1.5)
            )

            Label("Standard message rates may apply.", systemImage: "message.fill")
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)

            errorLabel

            PrimaryActionButton(
                title: "Send code",
                isBusy: auth.isBusy,
                isEnabled: phone.filter(\.isNumber).count >= 7
            ) {
                Task { await auth.requestCode(phone: phone) }
            }

            DemoModeRow(isBusy: auth.isBusy) { slot in
                phoneFocused = false
                Task { await auth.signInAsDemo(slot: slot) }
            }
        }
    }

    // MARK: - Code entry

    private var codeEntry: some View {
        VStack(spacing: 16) {
            ZStack {
                // Hidden field drives the segmented display below.
                TextField("", text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .focused($codeFocused)
                    .opacity(0.02)
                    .onChange(of: code) { _, newValue in
                        let digits = String(newValue.filter(\.isNumber).prefix(6))
                        if digits != newValue { code = digits }
                        if digits.count == 6 {
                            Task { await auth.verifyCode(digits) }
                        }
                    }

                HStack(spacing: 10) {
                    ForEach(0..<6, id: \.self) { index in
                        CodeSlot(
                            digit: digit(at: index),
                            isActive: codeFocused && index == min(code.count, 5)
                        )
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { codeFocused = true }
            }

            errorLabel

            PrimaryActionButton(
                title: "Verify",
                isBusy: auth.isBusy,
                isEnabled: code.count == 6
            ) {
                Task { await auth.verifyCode(code) }
            }

            ResendRow(
                countdown: auth.resendCountdown,
                canResend: auth.canResend
            ) {
                code = ""
                Task { await auth.resendCode() }
            }

            Button("Use a different number") {
                code = ""
                auth.restartSignIn()
                phoneFocused = true
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(Theme.textSecondary)
        }
        .onAppear { codeFocused = true }
    }

    private func digit(at index: Int) -> String? {
        guard index < code.count else { return nil }
        return String(Array(code)[index])
    }

    @ViewBuilder
    private var errorLabel: some View {
        if let message = auth.errorMessage {
            Label(message, systemImage: "exclamationmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(Theme.danger)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .transition(.opacity)
        }
    }

    private var footer: some View {
        Label("Anonymous by default. No profile, no real name.", systemImage: "eye.slash.fill")
            .font(.caption)
            .foregroundStyle(Theme.textTertiary)
            .padding(.bottom, 18)
    }
}

// MARK: - Demo mode (DEV ONLY)

/// Temporary escape hatch while SMS sign-in is being fixed.
///
/// Two slots are offered because most of Rocket Chat only comes alive with a second
/// person — run slot A on one device and slot B on another to talk to yourself.
///
/// - Warning: Delete this along with `AuthService.signInAsDemo` and the
///   `dev-signin` edge function before shipping.
private struct DemoModeRow: View {
    let isBusy: Bool
    let onSelect: (String) -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Rectangle()
                    .fill(Theme.textTertiary.opacity(0.25))
                    .frame(height: 1)
                Text("OR")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
                Rectangle()
                    .fill(Theme.textTertiary.opacity(0.25))
                    .frame(height: 1)
            }

            HStack(spacing: 10) {
                slotButton(title: "Skip as demo A", slot: "1")
                slotButton(title: "Skip as demo B", slot: "2")
            }

            Text("Temporary sign-in while SMS is being fixed.")
                .font(.caption2)
                .foregroundStyle(Theme.textTertiary)
        }
        .disabled(isBusy)
        .opacity(isBusy ? 0.5 : 1)
    }

    private func slotButton(title: String, slot: String) -> some View {
        Button {
            onSelect(slot)
        } label: {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.cyan)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Theme.surfaceElevated, in: Capsule())
                .overlay(
                    Capsule().stroke(Theme.cyan.opacity(0.35), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Pieces

private struct CodeSlot: View {
    let digit: String?
    let isActive: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surfaceElevated)
                .frame(width: 46, height: 58)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isActive ? Theme.accent : Color.clear, lineWidth: 1.5)
                )

            if let digit {
                Text(digit)
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(Theme.textPrimary)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.25), value: digit)
        .animation(.easeOut(duration: 0.15), value: isActive)
    }
}

/// "Didn't get it?" affordance that respects the backend's resend cooldown.
private struct ResendRow: View {
    let countdown: Int
    let canResend: Bool
    let onResend: () -> Void

    var body: some View {
        Group {
            if canResend {
                Button(action: onResend) {
                    Label("Send a new code", systemImage: "arrow.clockwise")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            } else {
                Label("You can request a new code in \(countdown)s", systemImage: "clock")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .animation(.easeOut(duration: 0.2), value: canResend)
    }
}

struct PrimaryActionButton: View {
    let title: String
    var isBusy: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                if isBusy {
                    ProgressView()
                        .tint(.black)
                } else {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.black)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                isEnabled && !isBusy
                    ? AnyShapeStyle(Theme.accentGradient)
                    : AnyShapeStyle(Theme.surfaceElevated),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .foregroundStyle(isEnabled ? .black : Theme.textTertiary)
        }
        .disabled(!isEnabled || isBusy)
        .animation(.easeOut(duration: 0.2), value: isEnabled)
    }
}

/// Slow-drifting scan lines that give the auth screen depth without a photo.
private struct ScannerBackdrop: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(Theme.accent.opacity(0.05), lineWidth: 1)
                        .frame(width: geo.size.width * (0.9 + CGFloat(index) * 0.45))
                        .offset(y: -geo.size.height * 0.18)
                }
                LinearGradient(
                    colors: [Theme.cyan.opacity(0.10), .clear],
                    startPoint: .top,
                    endPoint: .center
                )
            }
            .offset(y: phase)
            .onAppear {
                withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) {
                    phase = 18
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
