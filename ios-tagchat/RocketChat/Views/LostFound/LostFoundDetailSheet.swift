//
//  LostFoundDetailSheet.swift
//  RocketChat
//

import SwiftUI

struct LostFoundDetailSheet: View {
    let item: LostFoundItem
    let distance: String?
    /// Passes the chosen contact when the author picks someone to talk to, or nil
    /// when the viewer is reaching out to the author.
    let onOpenThread: (LostFoundContact?) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(LostFoundService.self) private var lostFound
    @Environment(AuthService.self) private var auth

    @State private var isPresentingReturn: Bool = false
    @State private var isConfirmingClose: Bool = false
    @State private var isPresentingShare: Bool = false

    private var live: LostFoundItem {
        lostFound.items.first(where: { $0.id == item.id }) ?? item
    }

    private var kind: LostFoundKind { live.itemKind }
    private var status: LostFoundStatus { live.itemStatus }
    private var isMine: Bool { auth.userID == live.authorId }

    private var contacts: [LostFoundContact] {
        lostFound.contacts[live.id] ?? []
    }

    /// The viewer has already reached out, so they're allowed to propose a return.
    private var hasContacted: Bool {
        guard let me = auth.userID else { return false }
        return contacts.contains { $0.userId == me }
    }

    private var isCounterpart: Bool {
        auth.userID != nil && live.returnCounterpartId == auth.userID
    }

    private var isProposer: Bool {
        auth.userID != nil && live.returnProposedBy == auth.userID
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if live.photoPath != nil {
                            LostFoundPhoto(item: live, height: 260, cornerRadius: 18)
                        }

                        header
                        metadata

                        if let body = live.body, !body.isEmpty {
                            Text(body)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        statusBlock
                        actions

                        if isMine, !contacts.isEmpty {
                            contactList
                        }

                        privacyNote
                    }
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isPresentingShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(kind.tint)
                    }
                    .accessibilityLabel("Share this post")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .sheet(isPresented: $isPresentingShare) {
                ShareSheet(items: shareItems)
            }
            .sheet(isPresented: $isPresentingReturn) {
                LostFoundReturnSheet(item: live)
            }
            .confirmationDialog(
                "Close this post?",
                isPresented: $isConfirmingClose,
                titleVisibility: .visible
            ) {
                Button("Close it", role: .destructive) {
                    Task {
                        if await lostFound.close(item: live) { dismiss() }
                    }
                }
                Button("Keep it up", role: .cancel) {}
            } message: {
                Text("This just takes it off the board — it won't be recorded as reunited with its owner.")
            }
        }
        .preferredColorScheme(.dark)
        .task { await lostFound.loadContacts(for: item) }
    }

    // MARK: - Sharing

    /// Text plus the link. Custom-scheme URLs aren't linkified by every app, so
    /// the sentence has to carry the meaning on its own if the link falls flat.
    private var shareItems: [Any] {
        [shareText, DeepLink.lostFoundItem(live.id).url]
    }

    /// Describes the post without naming anyone — the board is anonymous, and a
    /// shared link shouldn't be the thing that changes that.
    private var shareText: String {
        let quoted = "\u{201C}\(live.title)\u{201D}"

        // Resolved posts get honest wording rather than a plea for help that
        // would waste the recipient's time.
        if status.isResolved {
            return status == .reunited
                ? "\(quoted) made it back to its owner on Rocket Chat."
                : "This Rocket Chat post for \(quoted) has been closed."
        }

        switch (kind, isMine) {
        case (.lost, true):
            return "I lost \(quoted). If you've seen it, you can reach me anonymously on Rocket Chat."
        case (.lost, false):
            return "Someone near here lost \(quoted). Seen it? You can reach them anonymously on Rocket Chat."
        case (.found, true):
            return "I found \(quoted). If it's yours, you can reach me anonymously on Rocket Chat."
        case (.found, false):
            return "Someone near here found \(quoted). If it's yours, you can claim it anonymously on Rocket Chat."
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                LostFoundBadge(kind: kind)
                if status != .open {
                    LostFoundStatusChip(status: status)
                }
                Spacer(minLength: 0)
            }

            Text(live.title)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var metadata: some View {
        HStack(spacing: 10) {
            if let distance {
                LostFoundMetaPill(icon: "location.fill", text: distance, tint: Theme.cyan)
            }
            if let posted = RelativeAge.spelled(from: live.createdAt) {
                LostFoundMetaPill(icon: "clock", text: posted, tint: Theme.textSecondary)
            }
            if live.replyCount > 0 {
                LostFoundMetaPill(
                    icon: "bubble.left.fill",
                    text: "\(live.replyCount)",
                    tint: kind.tint
                )
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Status

    @ViewBuilder
    private var statusBlock: some View {
        switch status {
        case .pendingReturn:
            InfoBlock(
                icon: "hourglass",
                tint: Theme.cyan,
                title: isCounterpart ? "Waiting on you" : "Waiting on the other person",
                message: isCounterpart
                    ? "They've said this made it home. Confirming closes it for both of you."
                    : "You've said this made it home. It closes once they confirm."
            )
        case .reunited:
            InfoBlock(
                icon: "checkmark.seal.fill",
                tint: Theme.accent,
                title: "Reunited",
                message: "Both people confirmed this item made it back to its owner."
            )
        case .closed:
            InfoBlock(
                icon: "archivebox.fill",
                tint: Theme.textTertiary,
                title: "Closed",
                message: "The person who posted this took it off the board."
            )
        case .open:
            EmptyView()
        }
    }

    // MARK: - Actions

    @ViewBuilder
    private var actions: some View {
        VStack(spacing: 10) {
            if status == .pendingReturn, isCounterpart || isProposer {
                PrimaryActionButton(
                    title: isCounterpart ? "Review the return" : "Withdraw the return",
                    isBusy: lostFound.isBusy,
                    isEnabled: true,
                    action: { isPresentingReturn = true }
                )
            } else if !isMine, status == .open {
                PrimaryActionButton(
                    title: kind.contactTitle,
                    isBusy: lostFound.isBusy,
                    isEnabled: true,
                    action: { onOpenThread(nil) }
                )

                if hasContacted {
                    SecondaryActionButton(
                        title: "It made it home",
                        systemImage: "checkmark.circle",
                        tint: Theme.accent
                    ) {
                        isPresentingReturn = true
                    }
                }
            } else if isMine, status == .open {
                PrimaryActionButton(
                    title: "Mark it returned",
                    isBusy: lostFound.isBusy,
                    isEnabled: !contacts.isEmpty,
                    action: { isPresentingReturn = true }
                )

                if contacts.isEmpty {
                    Text("Once someone gets in touch, you can mark this returned together.")
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
            }

            if isMine, status != .reunited {
                SecondaryActionButton(
                    title: status == .closed ? "Put it back on the board" : "Close this post",
                    systemImage: status == .closed ? "arrow.counterclockwise" : "archivebox",
                    tint: status == .closed ? Theme.cyan : Theme.danger
                ) {
                    if status == .closed {
                        Task { await lostFound.reopen(item: live) }
                    } else {
                        isConfirmingClose = true
                    }
                }
            }
        }
    }

    // MARK: - Contacts

    private var contactList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Who's been in touch")

            VStack(spacing: 8) {
                ForEach(contacts) { contact in
                    Button {
                        onOpenThread(contact)
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(kind.tint.opacity(0.18))
                                    .frame(width: 36, height: 36)
                                Image(systemName: "person.fill.questionmark")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(kind.tint)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(contact.username)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                if let age = RelativeAge.compact(from: contact.contactedAt) {
                                    Text("Reached out \(age) ago")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }

                            Spacer(minLength: 0)

                            Image(systemName: "bubble.left.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Theme.textTertiary)
                        }
                        .padding(12)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var privacyNote: some View {
        Label(
            isMine
                ? "Each person who reaches out gets their own confidential thread in Chats."
                : "Your message opens a confidential thread. Your name stays hidden.",
            systemImage: "lock.fill"
        )
        .font(.caption2)
        .foregroundStyle(Theme.textTertiary)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Shared bits

struct LostFoundMetaPill: View {
    let icon: String
    let text: String
    let tint: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
            Text(text)
                .font(.caption2.weight(.medium))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.surfaceElevated, in: Capsule())
    }
}

/// Quiet explainer panel used for the return states.
struct InfoBlock: View {
    let icon: String
    let tint: Color
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tint.opacity(0.3), lineWidth: 1)
        )
    }
}

/// Outlined companion to `PrimaryActionButton`.
struct SecondaryActionButton: View {
    let title: String
    var systemImage: String?
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .semibold))
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(tint.opacity(0.35), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
