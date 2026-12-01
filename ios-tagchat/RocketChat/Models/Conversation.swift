//
//  Conversation.swift
//  RocketChat
//

import Foundation
import SwiftData

/// An anonymous conversation thread tied to a scanned identifier.
@Model
final class Conversation {
    @Attribute(.unique) var id: UUID
    /// Masked label shown in the UI (e.g. "Plate ••• 7G4").
    var title: String
    var kindRaw: String
    var createdAt: Date
    var lastActivityAt: Date
    /// The anonymous handle the local user is using in this thread.
    var myHandle: String
    /// TTL in seconds. 0 means forever.
    var ttlSeconds: Int
    /// Stable shared key used to resolve the Supabase room two devices join.
    var roomKey: String?
    /// Cached Supabase room id once resolved.
    var remoteRoomID: String?
    /// Timestamp of the newest message the user has actually seen. Nil means the
    /// thread has never been opened, so everything in it counts as unread.
    var lastReadAt: Date?
    /// Which half of the Chats tab this thread lives in. Defaults to `general`
    /// so every conversation that predates the split lands on the anonymous side.
    var scopeRaw: String = ChatScope.general.rawValue
    /// The other person's account id, for named 1:1 threads only.
    var peerUserID: String?
    /// The other person's app username, cached for when the address book has no
    /// entry for them.
    var peerUsername: String?

    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    var messages: [Message]

    init(
        id: UUID = UUID(),
        title: String,
        kind: TagKind,
        myHandle: String,
        ttl: ConversationTTL = .day,
        createdAt: Date = .now,
        roomKey: String? = nil,
        remoteRoomID: String? = nil,
        scope: ChatScope = .general,
        peerUserID: String? = nil,
        peerUsername: String? = nil
    ) {
        self.id = id
        self.title = title
        self.kindRaw = kind.rawValue
        self.myHandle = myHandle
        self.roomKey = roomKey
        self.remoteRoomID = remoteRoomID
        self.scopeRaw = scope.rawValue
        self.peerUserID = peerUserID
        self.peerUsername = peerUsername
        self.ttlSeconds = ttl.rawValue
        self.createdAt = createdAt
        self.lastActivityAt = createdAt
        self.lastReadAt = nil
        self.messages = []
    }

    var kind: TagKind {
        TagKind(rawValue: kindRaw) ?? .text
    }

    var scope: ChatScope {
        ChatScope(rawValue: scopeRaw) ?? .general
    }

    /// Named threads drop the anonymity affordances: no masked handle, no timer,
    /// no contact-reveal negotiation.
    var isDirect: Bool { scope == .contact }

    var ttl: ConversationTTL {
        get { ConversationTTL(rawValue: ttlSeconds) ?? .forever }
        set { ttlSeconds = newValue.rawValue }
    }

    var isEphemeral: Bool {
        ttlSeconds > 0
    }

    var expiresAt: Date? {
        guard ttlSeconds > 0 else { return nil }
        return Date(timeIntervalSince1970: createdAt.timeIntervalSince1970 + TimeInterval(ttlSeconds))
    }

    var isExpired: Bool {
        guard let expiresAt else { return false }
        return Date() > expiresAt
    }

    var timeRemaining: TimeInterval {
        guard let expiresAt else { return .infinity }
        return max(0, expiresAt.timeIntervalSinceNow)
    }

    var sortedMessages: [Message] {
        messages.sorted { $0.timestamp < $1.timestamp }
    }

    /// Incoming messages newer than the last time the user opened this thread.
    ///
    /// Only messages from other people count — your own sends never mark your
    /// own thread unread.
    var unreadCount: Int {
        let cutoff = lastReadAt ?? .distantPast
        return messages.reduce(into: 0) { total, message in
            if !message.isMine && message.timestamp > cutoff { total += 1 }
        }
    }

    var hasUnread: Bool { unreadCount > 0 }

    /// Mark everything currently in the thread as seen.
    func markRead() {
        let newest = messages.map(\.timestamp).max()
        // Never move the marker backwards, and cover the empty-thread case so an
        // opened-but-silent conversation doesn't re-alert on the next sync.
        let candidate = max(newest ?? .distantPast, lastReadAt ?? .distantPast)
        lastReadAt = candidate == .distantPast ? .now : candidate
    }

    var lastMessagePreview: String {
        if let last = sortedMessages.last {
            if last.isVoiceMessage {
                return "🎙 Voice note"
            }
            return last.text
        }
        return isDirect ? "Say hello" : "Say hello anonymously"
    }

    /// Up to two letters for the avatar placeholder on named threads.
    var initials: String {
        let letters = title
            .split(separator: " ")
            .compactMap { $0.first.map(String.init) }
            .prefix(2)
            .joined()
            .uppercased()
        return letters.isEmpty ? "?" : letters
    }
}
