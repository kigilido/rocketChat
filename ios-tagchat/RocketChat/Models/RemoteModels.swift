//
//  RemoteModels.swift
//  RocketChat
//
//  Codable mirrors of the Supabase tables. All are `nonisolated` + `Sendable`
//  because PostgREST decodes them off the main actor.
//

import Foundation

// MARK: - Profile

nonisolated struct Profile: Codable, Identifiable, Sendable, Equatable {
    let id: UUID
    let username: String
    let phoneLast4: String?

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case phoneLast4 = "phone_last4"
    }
}

nonisolated struct ProfileUsernameUpdate: Encodable, Sendable {
    let username: String
}

// MARK: - Contact handles

nonisolated struct ContactHandles: Codable, Sendable, Equatable {
    var instagram: String?
    var whatsapp: String?
    var telegram: String?
    var other: String?

    static let empty = ContactHandles(instagram: nil, whatsapp: nil, telegram: nil, other: nil)

    var isEmpty: Bool {
        [instagram, whatsapp, telegram, other]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .allSatisfy(\.isEmpty)
    }
}

nonisolated struct ContactHandlesUpsert: Encodable, Sendable {
    let userId: UUID
    let instagram: String?
    let whatsapp: String?
    let telegram: String?
    let other: String?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case instagram
        case whatsapp
        case telegram
        case other
    }
}

/// Row returned by the `get_room_contacts` RPC once a request is accepted.
nonisolated struct RevealedContact: Codable, Identifiable, Sendable, Equatable {
    let userId: UUID
    let username: String
    let instagram: String?
    let whatsapp: String?
    let telegram: String?
    let other: String?

    var id: UUID { userId }

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case username
        case instagram
        case whatsapp
        case telegram
        case other
    }

    /// Non-empty handles as (label, value, url) tuples for rendering.
    var links: [(label: String, value: String, url: URL?)] {
        var result: [(String, String, URL?)] = []
        if let handle = instagram?.normalizedHandle {
            result.append(("Instagram", "@\(handle)", URL(string: "https://instagram.com/\(handle)")))
        }
        if let handle = whatsapp?.normalizedHandle {
            let digits = handle.filter(\.isNumber)
            result.append(("WhatsApp", handle, URL(string: "https://wa.me/\(digits)")))
        }
        if let handle = telegram?.normalizedHandle {
            result.append(("Telegram", "@\(handle)", URL(string: "https://t.me/\(handle)")))
        }
        if let handle = other?.trimmingCharacters(in: .whitespaces), !handle.isEmpty {
            result.append(("Other", handle, nil))
        }
        return result
    }
}

extension String {
    /// Strip decorations users habitually type into handle fields.
    var normalizedHandle: String? {
        let cleaned = trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "@", with: "")
        return cleaned.isEmpty ? nil : cleaned
    }
}

// MARK: - Rooms

nonisolated struct Room: Codable, Identifiable, Sendable, Equatable {
    /// Every column the app reads for a room. Kept in one place so a new field
    /// can't be added to some queries and forgotten in others.
    static let columns = "id, room_key, kind, label, drop_id, created_at, expires_at, owner_id, is_moderated"

    let id: UUID
    let roomKey: String
    let kind: String
    let label: String
    let dropId: UUID?
    let createdAt: Date?
    let expiresAt: Date?
    /// Set once a plate claim over this room's key has been verified.
    let ownerId: UUID?
    /// True when the owner has to approve everyone who joins.
    let isModerated: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case roomKey = "room_key"
        case kind
        case label
        case dropId = "drop_id"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
        case ownerId = "owner_id"
        case isModerated = "is_moderated"
    }

    var moderated: Bool { isModerated ?? false }
}

// MARK: - Plate ownership

nonisolated enum PlateClaimStatus: String, Codable, Sendable {
    case pending
    case verified
    case contested
    case rejected
    case withdrawn
}

nonisolated struct PlateClaim: Codable, Identifiable, Sendable, Equatable {
    static let columns = "id, room_key, claimant_id, status, evidence_path, verify_after, created_at, verified_at"

    let id: UUID
    let roomKey: String
    let claimantId: UUID
    let status: String
    let evidencePath: String?
    /// When an uncontested claim becomes the verified owner.
    let verifyAfter: Date?
    let createdAt: Date?
    let verifiedAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case roomKey = "room_key"
        case claimantId = "claimant_id"
        case status
        case evidencePath = "evidence_path"
        case verifyAfter = "verify_after"
        case createdAt = "created_at"
        case verifiedAt = "verified_at"
    }

    var state: PlateClaimStatus { PlateClaimStatus(rawValue: status) ?? .pending }

    /// Seconds left in the challenge window, or nil once it's closed.
    var timeUntilVerified: TimeInterval? {
        guard state == .pending, let verifyAfter else { return nil }
        let remaining = verifyAfter.timeIntervalSinceNow
        return remaining > 0 ? remaining : nil
    }
}

nonisolated struct ClaimWithdraw: Encodable, Sendable {
    let status: String
}

/// Someone waiting for the plate owner to let them into the room.
nonisolated struct PendingMember: Codable, Identifiable, Sendable, Equatable {
    let requestId: UUID
    let userId: UUID
    let username: String
    let createdAt: Date?

    var id: UUID { requestId }

    enum CodingKeys: String, CodingKey {
        case requestId = "request_id"
        case userId = "user_id"
        case username
        case createdAt = "created_at"
    }
}

/// Where the local user stands with a room they've tried to enter.
nonisolated enum RoomAccess: String, Codable, Sendable {
    case active
    case pending
    case denied
}

nonisolated struct RoomInsert: Encodable, Sendable {
    let roomKey: String
    let kind: String
    let label: String
    let dropId: UUID?
    let createdBy: UUID
    let expiresAt: Date?

    enum CodingKeys: String, CodingKey {
        case roomKey = "room_key"
        case kind
        case label
        case dropId = "drop_id"
        case createdBy = "created_by"
        case expiresAt = "expires_at"
    }
}

nonisolated struct RoomMemberInsert: Encodable, Sendable {
    let roomId: UUID
    let userId: UUID

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
        case userId = "user_id"
    }
}

// MARK: - Direct threads

/// A row returned by the `lookup_phones` RPC: someone whose number is in the
/// address book and who already has an account.
nonisolated struct PhoneMatch: Codable, Identifiable, Sendable, Equatable {
    let userId: UUID
    let username: String
    let phoneHash: String

    var id: UUID { userId }

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case username
        case phoneHash = "phone_hash"
    }
}

nonisolated enum DirectThreadStatus: String, Codable, Sendable {
    case pending
    case accepted
    case ignore
    case block
}

/// The named 1:1 relationship between two accounts.
nonisolated struct DirectThread: Codable, Identifiable, Sendable, Equatable {
    static let columns = "room_id, user_low, user_high, initiator_id, status, created_at"

    let roomId: UUID
    let userLow: UUID
    let userHigh: UUID
    let initiatorId: UUID
    let status: String
    let createdAt: Date?

    var id: UUID { roomId }

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
        case userLow = "user_low"
        case userHigh = "user_high"
        case initiatorId = "initiator_id"
        case status
        case createdAt = "created_at"
    }

    var state: DirectThreadStatus { DirectThreadStatus(rawValue: status) ?? .pending }

    /// The account id of the other participant.
    func peerID(me: UUID) -> UUID { userLow == me ? userHigh : userLow }

    /// The shared key both devices resolve to. Must mirror exactly what the
    /// `open_direct_room` routine builds, or the two sides would cache separate
    /// local conversations for the same room.
    var roomKey: String {
        "direct:\(userLow.uuidString.lowercased()):\(userHigh.uuidString.lowercased())"
    }

    /// True when this is an unanswered request waiting on `me` to decide.
    func isIncomingRequest(me: UUID) -> Bool {
        state == .pending && initiatorId != me
    }
}

/// One row of the `open_direct_room` RPC result.
nonisolated struct DirectRoomHandle: Codable, Sendable, Equatable {
    let roomId: UUID
    let roomKey: String
    let status: String
    let initiatorId: UUID

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
        case roomKey = "room_key"
        case status
        case initiatorId = "initiator_id"
    }

    var state: DirectThreadStatus { DirectThreadStatus(rawValue: status) ?? .pending }
}

// MARK: - Messages

nonisolated struct RemoteMessage: Codable, Identifiable, Sendable, Equatable {
    let id: UUID
    let roomId: UUID
    let senderId: UUID?
    let kind: String
    let body: String?
    let audioPath: String?
    let duration: Double?
    let reactions: [String: [String]]
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case roomId = "room_id"
        case senderId = "sender_id"
        case kind
        case body
        case audioPath = "audio_path"
        case duration
        case reactions
        case createdAt = "created_at"
    }

    var isVoice: Bool { kind == "voice" }
}

nonisolated struct MessageInsert: Encodable, Sendable {
    let id: UUID
    let roomId: UUID
    let senderId: UUID
    let kind: String
    let body: String?
    let audioPath: String?
    let duration: Double?

    enum CodingKeys: String, CodingKey {
        case id
        case roomId = "room_id"
        case senderId = "sender_id"
        case kind
        case body
        case audioPath = "audio_path"
        case duration
    }
}

nonisolated struct MessageReactionsUpdate: Encodable, Sendable {
    let reactions: [String: [String]]
}

// MARK: - Contact requests

nonisolated enum ContactRequestStatus: String, Codable, Sendable {
    case pending
    case accepted
    case declined
}

nonisolated struct ContactRequest: Codable, Identifiable, Sendable, Equatable {
    let id: UUID
    let roomId: UUID
    let requesterId: UUID
    let status: String
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case roomId = "room_id"
        case requesterId = "requester_id"
        case status
        case createdAt = "created_at"
    }

    var state: ContactRequestStatus { ContactRequestStatus(rawValue: status) ?? .pending }
}

nonisolated struct ContactRequestInsert: Encodable, Sendable {
    let roomId: UUID
    let requesterId: UUID

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
        case requesterId = "requester_id"
    }
}

nonisolated struct ContactRequestResolve: Encodable, Sendable {
    let status: String
    let resolvedAt: Date

    enum CodingKeys: String, CodingKey {
        case status
        case resolvedAt = "resolved_at"
    }
}

// MARK: - Drops

nonisolated struct Drop: Codable, Identifiable, Sendable, Equatable {
    let id: UUID
    let authorId: UUID
    let category: String
    let title: String
    let body: String?
    let lat: Double
    let lng: Double
    let replyCount: Int
    let createdAt: Date?
    let expiresAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case authorId = "author_id"
        case category
        case title
        case body
        case lat
        case lng
        case replyCount = "reply_count"
        case createdAt = "created_at"
        case expiresAt = "expires_at"
    }

    var dropCategory: DropCategory { DropCategory(rawValue: category) ?? .question }

    var isExpired: Bool {
        guard let expiresAt else { return false }
        return expiresAt < Date()
    }
}

nonisolated struct DropInsert: Encodable, Sendable {
    let authorId: UUID
    let category: String
    let title: String
    let body: String?
    let lat: Double
    let lng: Double
    let expiresAt: Date?

    enum CodingKeys: String, CodingKey {
        case authorId = "author_id"
        case category
        case title
        case body
        case lat
        case lng
        case expiresAt = "expires_at"
    }
}

nonisolated struct DropReply: Codable, Identifiable, Sendable {
    let id: UUID
    let dropId: UUID
    let userId: UUID
    let roomId: UUID

    enum CodingKeys: String, CodingKey {
        case id
        case dropId = "drop_id"
        case userId = "user_id"
        case roomId = "room_id"
    }
}

nonisolated struct DropReplyInsert: Encodable, Sendable {
    let dropId: UUID
    let userId: UUID
    let roomId: UUID

    enum CodingKeys: String, CodingKey {
        case dropId = "drop_id"
        case userId = "user_id"
        case roomId = "room_id"
    }
}

// MARK: - Lost & Found

nonisolated struct LostFoundItem: Codable, Identifiable, Sendable, Equatable {
    static let columns = """
    id, author_id, kind, title, body, photo_path, lat, lng, status, \
    return_proposed_by, return_counterpart_id, return_proposed_at, \
    reunited_at, closed_at, reply_count, last_activity_at, created_at
    """

    let id: UUID
    let authorId: UUID
    let kind: String
    let title: String
    let body: String?
    let photoPath: String?
    let lat: Double
    let lng: Double
    let status: String
    let returnProposedBy: UUID?
    let returnCounterpartId: UUID?
    let returnProposedAt: Date?
    let reunitedAt: Date?
    let closedAt: Date?
    let replyCount: Int
    let lastActivityAt: Date?
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case authorId = "author_id"
        case kind
        case title
        case body
        case photoPath = "photo_path"
        case lat
        case lng
        case status
        case returnProposedBy = "return_proposed_by"
        case returnCounterpartId = "return_counterpart_id"
        case returnProposedAt = "return_proposed_at"
        case reunitedAt = "reunited_at"
        case closedAt = "closed_at"
        case replyCount = "reply_count"
        case lastActivityAt = "last_activity_at"
        case createdAt = "created_at"
    }

    var itemKind: LostFoundKind { LostFoundKind(rawValue: kind) ?? .lost }
    var itemStatus: LostFoundStatus { LostFoundStatus(rawValue: status) ?? .open }

    /// Room keys are derived, not stored: `open_lost_found_thread` builds the
    /// same string, so either side can address a thread without a lookup.
    func roomKey(forReplier replier: UUID) -> String {
        "lf:\(id.uuidString.lowercased()):\(replier.uuidString.lowercased())"
    }

    /// True once the post has gone quiet long enough to nudge its author.
    /// Nothing auto-expires here, so this is what keeps the board from silting up.
    func isDormant(now: Date = .now, after days: Int = 21) -> Bool {
        guard itemStatus == .open, let stamp = lastActivityAt else { return false }
        return now.timeIntervalSince(stamp) > Double(days) * 86_400
    }
}

nonisolated struct LostFoundItemInsert: Encodable, Sendable {
    let authorId: UUID
    let kind: String
    let title: String
    let body: String?
    let photoPath: String?
    let lat: Double
    let lng: Double

    enum CodingKeys: String, CodingKey {
        case authorId = "author_id"
        case kind
        case title
        case body
        case photoPath = "photo_path"
        case lat
        case lng
    }
}

nonisolated struct LostFoundReplyRow: Codable, Identifiable, Sendable {
    let id: UUID
    let itemId: UUID
    let userId: UUID
    let roomId: UUID
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case itemId = "item_id"
        case userId = "user_id"
        case roomId = "room_id"
        case createdAt = "created_at"
    }
}

/// Someone who has been in touch about an item. The author picks from these
/// when proposing that the item made it home.
nonisolated struct LostFoundContact: Identifiable, Sendable, Equatable {
    let userId: UUID
    let username: String
    let contactedAt: Date?

    var id: UUID { userId }
}
