//
//  ChatListView.swift
//  RocketChat
//

import SwiftUI
import SwiftData

/// The Chat tab. Two sides behind one toggle: anonymous threads the real world
/// generated (General) and named 1:1 threads with people you know (Contacts).
struct ChatListView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthService.self) private var auth
    @Environment(ContactsService.self) private var contacts
    @Environment(DirectMessageService.self) private var directMessages

    @Query(sort: \Conversation.lastActivityAt, order: .reverse)
    private var conversations: [Conversation]

    @AppStorage("tagchat.chatScope") private var storedScope: String = ChatScope.general.rawValue

    @State private var scope: ChatScope = .general
    @State private var isPresentingNewChat = false
    @State private var isPresentingRequests = false

    /// Optional conversation to deep-link into (e.g. right after a scan).
    @Binding var route: Conversation?

    private var activeConversations: [Conversation] {
        conversations.filter { !$0.isExpired }
    }

    private func conversations(in scope: ChatScope) -> [Conversation] {
        activeConversations.filter { $0.scope == scope }
    }

    private func unread(in scope: ChatScope) -> Int {
        conversations(in: scope).reduce(into: 0) { $0 += $1.unreadCount }
    }

    private var visible: [Conversation] {
        conversations(in: scope)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                Theme.backgroundGradient.ignoresSafeArea()

                VStack(spacing: 0) {
                    ChatScopeToggle(
                        scope: $scope,
                        generalUnread: unread(in: .general),
                        contactUnread: unread(in: .contact)
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)

                    content
                }

                if scope == .contact {
                    newChatButton
                }
            }
            .navigationTitle("Chats")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .navigationDestination(for: Conversation.self) { conversation in
                ConversationView(conversation: conversation)
            }
            .navigationDestination(item: $route) { conversation in
                ConversationView(conversation: conversation)
            }
            .sheet(isPresented: $isPresentingNewChat) {
                NewDirectChatView { conversation in
                    isPresentingNewChat = false
                    scope = .contact
                    route = conversation
                }
            }
            .sheet(isPresented: $isPresentingRequests) {
                MessageRequestsView()
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            scope = ChatScope(rawValue: storedScope) ?? .general
        }
        .onChange(of: scope) { _, newValue in
            storedScope = newValue.rawValue
        }
        .task(id: auth.userID) {
            await refreshDirect()
        }
    }

    @ViewBuilder
    private var content: some View {
        Group {
            if visible.isEmpty && !(scope == .contact && directMessages.pendingRequestCount > 0) {
                EmptyChatState(scope: scope)
                    .frame(maxHeight: .infinity)
            } else {
                list
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.22), value: scope)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if scope == .contact, directMessages.pendingRequestCount > 0 {
                    RequestsBanner(count: directMessages.pendingRequestCount) {
                        isPresentingRequests = true
                    }
                }

                ForEach(visible) { conversation in
                    NavigationLink(value: conversation) {
                        ConversationRow(conversation: conversation)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.top, 4)
            .padding(.bottom, scope == .contact ? 92 : 16)
        }
        .refreshable { await refreshDirect() }
    }

    private var newChatButton: some View {
        Button {
            isPresentingNewChat = true
        } label: {
            Image(systemName: "square.and.pencil")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Theme.background)
                .frame(width: 58, height: 58)
                .background(Theme.accentGradient, in: Circle())
                .shadow(color: Theme.accent.opacity(0.35), radius: 14, y: 6)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 24)
        .accessibilityLabel("New chat")
    }

    /// Pull named threads and refresh which contacts are on the app.
    private func refreshDirect() async {
        guard let userID = auth.userID else {
            // Signed out — drop the previous account's directory so a second
            // sign-in on the same device never sees stale matches.
            directMessages.reset()
            return
        }
        if contacts.isAuthorized {
            if contacts.entries.isEmpty { await contacts.load() }
            await directMessages.syncContacts(with: contacts)
        }
        await directMessages.refresh(myUserID: userID, contacts: contacts, context: modelContext)
    }
}

// MARK: - Rows

private struct ConversationRow: View {
    let conversation: Conversation

    private var unread: Int { conversation.unreadCount }

    var body: some View {
        HStack(spacing: 14) {
            avatar

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(conversation.title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    if conversation.isEphemeral {
                        EphemeralTag(conversation: conversation)
                    }
                }
                Text(conversation.lastMessagePreview)
                    .font(unread > 0 ? .subheadline.weight(.semibold) : .subheadline)
                    .foregroundStyle(unread > 0 ? Theme.textPrimary : Theme.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                Text(conversation.lastActivityAt, format: .dateTime.hour().minute())
                    .font(.caption)
                    .foregroundStyle(unread > 0 ? Theme.accent : Theme.textTertiary)
                if unread > 0 {
                    UnreadBadge(count: unread)
                }
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Theme.accent.opacity(unread > 0 ? 0.35 : 0), lineWidth: 1)
        )
        .animation(.spring(duration: 0.3), value: unread)
    }

    /// Named threads get a round monogram; anonymous ones keep the tag glyph and
    /// its incognito marker, so the two sides read differently at a glance.
    @ViewBuilder
    private var avatar: some View {
        ZStack {
            if conversation.isDirect {
                Circle()
                    .fill(Theme.cyan.opacity(unread > 0 ? 0.3 : 0.18))
                    .frame(width: 52, height: 52)
                Text(conversation.initials)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.cyan)
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(conversation.kind.tint.opacity(unread > 0 ? 0.28 : 0.16))
                    .frame(width: 52, height: 52)
                Image(systemName: conversation.kind.systemImage)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(conversation.kind.tint)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if !conversation.isDirect {
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(4)
                    .background(Circle().fill(Theme.background))
                    .offset(x: -2, y: 2)
                    .accessibilityLabel("Anonymous chat")
            }
        }
        .overlay(alignment: .topTrailing) {
            if unread > 0 {
                Circle()
                    .fill(Theme.accent)
                    .frame(width: 11, height: 11)
                    .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                    .offset(x: 3, y: -3)
            }
        }
    }
}

/// Slim call-to-action shown above the Contacts list when requests are waiting.
private struct RequestsBanner: View {
    let count: Int
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Theme.accentSoft)
                        .frame(width: 38, height: 38)
                    Image(systemName: "tray.full.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(count == 1 ? "1 message request" : "\(count) message requests")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("From people you haven't chatted with")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(12)
            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

/// Lime count pill shown on unread conversation rows.
private struct UnreadBadge: View {
    let count: Int
    @State private var hasAppeared: Bool = false

    var body: some View {
        Text(count > 99 ? "99+" : "\(count)")
            .font(.system(size: 12, weight: .heavy))
            .monospacedDigit()
            .foregroundStyle(Theme.background)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .frame(minWidth: 22)
            .background(Theme.accentGradient, in: Capsule())
            .scaleEffect(hasAppeared ? 1 : 0.5)
            .onAppear {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { hasAppeared = true }
            }
            .accessibilityLabel("\(count) unread messages")
    }
}

/// Small pill showing the ephemeral status of a conversation.
private struct EphemeralTag: View {
    let conversation: Conversation

    private var remaining: TimeInterval {
        conversation.timeRemaining
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "clock.fill")
                .font(.system(size: 8))
            Text(remaining < 3600 ? "<1h" : conversation.ttl.label)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundStyle(remaining < 3600 ? Theme.danger : Theme.cyan)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            (remaining < 3600 ? Theme.danger.opacity(0.15) : Theme.cyan.opacity(0.12)),
            in: Capsule()
        )
    }
}

private struct EmptyChatState: View {
    let scope: ChatScope

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: scope == .general ? "bubble.left.and.bubble.right" : "person.crop.circle.badge.plus")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(Theme.accent)
            Text(scope == .general ? "No anonymous chats yet" : "No contact chats yet")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(scope == .general
                 ? "Scan a license plate, QR code, or sign —\nor answer a drop on the map."
                 : "Tap the compose button to message\nsomeone from your contacts or by number.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
