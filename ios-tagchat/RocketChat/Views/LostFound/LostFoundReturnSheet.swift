//
//  LostFoundReturnSheet.swift
//  RocketChat
//
//  The two-sided return handshake. One person proposes, the other confirms —
//  neither side can close an item as reunited alone.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct LostFoundReturnSheet: View {
    let item: LostFoundItem

    @Environment(\.dismiss) private var dismiss
    @Environment(LostFoundService.self) private var lostFound
    @Environment(AuthService.self) private var auth

    @State private var chosenContact: UUID?
    @State private var isCelebrating: Bool = false

    private enum Mode {
        /// Nobody has proposed yet — the viewer is starting the handshake.
        case propose
        /// The viewer is the named counterpart and can complete it.
        case confirm
        /// The viewer proposed and is waiting on the other side.
        case waiting
    }

    private var live: LostFoundItem {
        lostFound.items.first(where: { $0.id == item.id }) ?? item
    }

    private var isMine: Bool { auth.userID == live.authorId }

    private var contacts: [LostFoundContact] {
        lostFound.contacts[live.id] ?? []
    }

    private var mode: Mode {
        guard live.itemStatus == .pendingReturn else { return .propose }
        return live.returnCounterpartId == auth.userID ? .confirm : .waiting
    }

    /// The author must name who they handed it to; everyone else is implicitly
    /// proposing against the author.
    private var needsCounterpart: Bool {
        mode == .propose && isMine
    }

    private var canSubmit: Bool {
        guard !lostFound.isBusy else { return false }
        guard needsCounterpart else { return true }
        return chosenContact != nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        hero
                        explainer

                        if needsCounterpart {
                            counterpartPicker
                        }

                        actions
                    }
                    .padding(20)
                }

                if isCelebrating {
                    CelebrationOverlay()
                        .transition(.opacity)
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .alert(
                "Couldn't do that",
                isPresented: Binding(
                    get: { lostFound.errorMessage != nil },
                    set: { if !$0 { lostFound.errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { lostFound.errorMessage = nil }
            } message: {
                Text(lostFound.errorMessage ?? "")
            }
        }
        .preferredColorScheme(.dark)
        .task { await lostFound.loadContacts(for: item) }
    }

    private var navigationTitle: String {
        switch mode {
        case .propose: return "Mark it returned"
        case .confirm: return "Confirm the return"
        case .waiting: return "Pending return"
        }
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 52, height: 52)
                    Image(systemName: mode == .confirm ? "hand.raised.fingers.spread.fill" : "arrow.turn.up.right")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    LostFoundBadge(kind: live.itemKind, compact: true)
                    Text(live.title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - Explainer

    private var explainer: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch mode {
            case .propose:
                InfoBlock(
                    icon: "person.2.fill",
                    tint: Theme.cyan,
                    title: "It takes both of you",
                    message: isMine
                        ? "Saying it made it home asks the other person to confirm. Until they do, this post stays open."
                        : "Saying it made it home asks the person who posted this to confirm. Until they do, the post stays open."
                )
            case .confirm:
                InfoBlock(
                    icon: "checkmark.seal.fill",
                    tint: Theme.accent,
                    title: "You have the final say",
                    message: "The other person says this item made it back to its owner. Confirming marks it reunited for both of you. If that's not right, decline and it goes back to open."
                )
            case .waiting:
                InfoBlock(
                    icon: "hourglass",
                    tint: Theme.cyan,
                    title: "Waiting on them",
                    message: "You've said this made it home. It stays pending until the other person confirms — you can withdraw any time before then."
                )
            }

            if mode != .propose, let proposed = RelativeAge.spelled(from: live.returnProposedAt) {
                Label("Proposed \(proposed)", systemImage: "clock")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    // MARK: - Counterpart

    private var counterpartPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Who did you hand it to?")

            if contacts.isEmpty {
                Text("Nobody has been in touch about this item yet.")
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
            } else {
                VStack(spacing: 8) {
                    ForEach(contacts) { contact in
                        Button {
                            withAnimation(.spring(duration: 0.25)) {
                                chosenContact = chosenContact == contact.userId ? nil : contact.userId
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: chosenContact == contact.userId
                                      ? "checkmark.circle.fill"
                                      : "circle")
                                    .font(.system(size: 18))
                                    .foregroundStyle(chosenContact == contact.userId
                                                     ? Theme.accent
                                                     : Theme.textTertiary)

                                Text(contact.username)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)

                                Spacer(minLength: 0)

                                if let age = RelativeAge.compact(from: contact.contactedAt) {
                                    Text(age)
                                        .font(.caption2)
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }
                            .padding(14)
                            .background(
                                Theme.surface,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(
                                        chosenContact == contact.userId
                                            ? Theme.accent.opacity(0.5)
                                            : .clear,
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Actions

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 10) {
            switch mode {
            case .propose:
                PrimaryActionButton(
                    title: "It made it home",
                    isBusy: lostFound.isBusy,
                    isEnabled: canSubmit,
                    action: propose
                )
            case .confirm:
                PrimaryActionButton(
                    title: "Yes, confirm it",
                    isBusy: lostFound.isBusy,
                    isEnabled: !lostFound.isBusy,
                    action: confirm
                )
                SecondaryActionButton(
                    title: "That's not right",
                    systemImage: "xmark.circle",
                    tint: Theme.danger,
                    action: withdraw
                )
            case .waiting:
                SecondaryActionButton(
                    title: "Withdraw the return",
                    systemImage: "arrow.uturn.backward",
                    tint: Theme.danger,
                    action: withdraw
                )
            }
        }
    }

    private func propose() {
        Task {
            let ok = await lostFound.proposeReturn(item: live, counterpart: chosenContact)
            if ok { dismiss() }
        }
    }

    private func confirm() {
        Task {
            guard await lostFound.confirmReturn(item: live) else { return }

            #if canImport(UIKit)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            #endif

            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                isCelebrating = true
            }
            try? await Task.sleep(for: .seconds(1.5))
            dismiss()
        }
    }

    private func withdraw() {
        Task {
            let ok = await lostFound.withdrawReturn(item: live)
            if ok { dismiss() }
        }
    }
}

// MARK: - Celebration

/// Brief moment of delight when a handshake completes. Restrained: one seal, one
/// ring, no confetti storm.
private struct CelebrationOverlay: View {
    @State private var scale: CGFloat = 0.4
    @State private var ring: CGFloat = 0.6
    @State private var ringOpacity: Double = 0.9

    var body: some View {
        ZStack {
            Theme.background.opacity(0.88).ignoresSafeArea()

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .strokeBorder(Theme.accent, lineWidth: 2)
                        .frame(width: 120, height: 120)
                        .scaleEffect(ring)
                        .opacity(ringOpacity)

                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 58, weight: .semibold))
                        .foregroundStyle(Theme.accentGradient)
                        .scaleEffect(scale)
                }

                Text("Reunited")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)

                Text("Nice one. That's one thing back where it belongs.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { scale = 1 }
            withAnimation(.easeOut(duration: 1.1)) {
                ring = 1.6
                ringOpacity = 0
            }
        }
    }
}
