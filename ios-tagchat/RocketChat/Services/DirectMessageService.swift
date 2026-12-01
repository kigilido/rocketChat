//
//  DirectMessageService.swift
//  RocketChat
//
//  Owns the named side of the Chats tab: resolving phone numbers to accounts,
//  opening 1:1 rooms, and triaging incoming message requests.
//

import Foundation
import SwiftData
import Supabase

/// Somebody the local user can start a named chat with.
struct DirectoryPerson: Identifiable, Equatable, Sendable {
    let userID: UUID
    let username: String
    /// Address-book name when we have one, otherwise the app username.
    let displayName: String
    let imageData: Data?
    let phoneHash: String

    var id: UUID { userID }
    /// True when the name came from the device address book rather than the app.
    var isSaved: Bool { displayName != username }
}

/// A request waiting on the local user's decision, with enough context to judge.
struct MessageRequest: Identifiable, Equatable, Sendable {
    let thread: DirectThread
    let person: DirectoryPerson?
    let username: String
    let preview: String?

    var id: UUID { thread.roomId }
    var displayName: String { person?.displayName ?? username }
}

@Observable
@MainActor
final class DirectMessageService {
    private(set) var threads: [DirectThread] = []
    /// Address-book people who already have an account, keyed off the last sync.
    private(set) var matches: [DirectoryPerson] = []
    private(set) var requests: [MessageRequest] = []
    private(set) var isSyncing: Bool = false
    private(set) var lastSyncedAt: Date?
    var errorMessage: String?

    /// Usernames resolved for peers, so a thread always has something to show.
    private var usernames: [UUID: String] = [:]
    /// Hash -> address-book identity, refreshed on every contact sync.
    private var contactsByHash: [String: AddressBookEntry] = [:]
    /// Peer user id -> the hash we matched them on.
    private var hashByUser: [UUID: String] = [:]

    var pendingRequestCount: Int { requests.count }

    // MARK: - Contact sync

    /// Ask the directory which of the device's contacts already have accounts.
    ///
    /// Only salted-free SHA-256 digests are sent; the server can't reverse them
    /// into numbers and never learns about contacts who aren't users.
    func syncContacts(with contacts: ContactsService) async {
        let entries = contacts.entries
        guard !entries.isEmpty else {
            matches = []
            contactsByHash = [:]
            return
        }

        isSyncing = true
        defer { isSyncing = false }

        contactsByHash = entries.reduce(into: [:]) { table, entry in
            for hash in entry.hashes where table[hash] == nil {
                table[hash] = entry
            }
        }

        nonisolated struct Params: Encodable, Sendable {
            let p_hashes: [String]
        }

        do {
            // Chunked so a large address book doesn't produce an oversized body.
            let allHashes = Array(contactsByHash.keys)
            var found: [PhoneMatch] = []
            for chunk in stride(from: 0, to: allHashes.count, by: 500) {
                let slice = Array(allHashes[chunk..<min(chunk + 500, allHashes.count)])
                let page: [PhoneMatch] = try await supabase
                    .rpc("lookup_phones", params: Params(p_hashes: slice))
                    .execute()
                    .value
                found.append(contentsOf: page)
            }

            var people: [DirectoryPerson] = []
            var seen = Set<UUID>()
            for match in found where !seen.contains(match.userId) {
                seen.insert(match.userId)
                usernames[match.userId] = match.username
                hashByUser[match.userId] = match.phoneHash
                let entry = contactsByHash[match.phoneHash]
                people.append(DirectoryPerson(
                    userID: match.userId,
                    username: match.username,
                    displayName: entry?.name ?? match.username,
                    imageData: entry?.imageData,
                    phoneHash: match.phoneHash
                ))
            }

            matches = people.sorted {
                $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
            }
            lastSyncedAt = .now
        } catch {
            print("syncContacts failed: \(error)")
            errorMessage = "Couldn't check which contacts are on Rocket Chat."
        }
    }

    /// Resolve a single typed phone number to an account, if one exists.
    func findPerson(phone raw: String) async -> DirectoryPerson? {
        let candidates = PhoneNumber.candidates(for: raw)
        guard !candidates.isEmpty else { return nil }

        nonisolated struct Params: Encodable, Sendable {
            let p_hashes: [String]
        }

        do {
            let found: [PhoneMatch] = try await supabase
                .rpc("lookup_phones", params: Params(p_hashes: candidates.map(PhoneNumber.hash)))
                .execute()
                .value

            guard let match = found.first else { return nil }
            usernames[match.userId] = match.username
            hashByUser[match.userId] = match.phoneHash
            let entry = contactsByHash[match.phoneHash]
            return DirectoryPerson(
                userID: match.userId,
                username: match.username,
                displayName: entry?.name ?? match.username,
                imageData: entry?.imageData,
                phoneHash: match.phoneHash
            )
        } catch {
            print("findPerson failed: \(error)")
            errorMessage = "Couldn't look up that number."
            return nil
        }
    }

    // MARK: - Threads

    /// Pull every named thread, mirror the live ones into SwiftData, and rebuild
    /// the pending-request queue.
    func refresh(myUserID: UUID, contacts: ContactsService, context: ModelContext) async {
        do {
            let rows: [DirectThread] = try await supabase
                .from("direct_threads")
                .select(DirectThread.columns)
                .order("created_at", ascending: false)
                .execute()
                .value
            threads = rows
        } catch {
            print("DirectMessageService.refresh failed: \(error)")
            return
        }

        await loadUsernames(for: threads.map { $0.peerID(me: myUserID) })

        // Contacts you already have saved skip the request step entirely.
        for thread in threads where thread.isIncomingRequest(me: myUserID) {
            let peer = thread.peerID(me: myUserID)
            if let hash = hashByUser[peer], contactsByHash[hash] != nil {
                await resolve(thread: thread, action: .accept, myUserID: myUserID, context: context)
            }
        }

        rebuildRequests(myUserID: myUserID)
        syncLocalConversations(myUserID: myUserID, contacts: contacts, context: context)
    }

    /// Threads the user has actually agreed to, from either side.
    private func visibleThreads(myUserID: UUID) -> [DirectThread] {
        threads.filter { $0.state == .accepted || ($0.state == .pending && $0.initiatorId == myUserID) }
    }

    private func rebuildRequests(myUserID: UUID) {
        let incoming = threads.filter { $0.isIncomingRequest(me: myUserID) }
        requests = incoming.map { thread in
            let peer = thread.peerID(me: myUserID)
            let name = usernames[peer] ?? "Someone"
            return MessageRequest(
                thread: thread,
                person: person(for: peer, username: name),
                username: name,
                preview: previews[thread.roomId]
            )
        }
        Task { await loadPreviews(for: incoming) }
    }

    private var previews: [UUID: String] = [:]

    /// Fetch the opening line of each request so the user can judge it.
    private func loadPreviews(for pending: [DirectThread]) async {
        for thread in pending where previews[thread.roomId] == nil {
            do {
                let rows: [RemoteMessage] = try await supabase
                    .from("messages")
                    .select("id, room_id, sender_id, kind, body, audio_path, duration, reactions, created_at")
                    .eq("room_id", value: thread.roomId)
                    .order("created_at", ascending: true)
                    .limit(1)
                    .execute()
                    .value
                guard let first = rows.first else { continue }
                previews[thread.roomId] = first.isVoice ? "🎙 Voice note" : (first.body ?? "")
            } catch {
                print("loadPreviews failed: \(error)")
            }
        }

        requests = requests.map { request in
            guard let preview = previews[request.thread.roomId], request.preview == nil else { return request }
            return MessageRequest(
                thread: request.thread,
                person: request.person,
                username: request.username,
                preview: preview
            )
        }
    }

    private func person(for userID: UUID, username: String) -> DirectoryPerson? {
        guard let hash = hashByUser[userID] else { return nil }
        let entry = contactsByHash[hash]
        return DirectoryPerson(
            userID: userID,
            username: username,
            displayName: entry?.name ?? username,
            imageData: entry?.imageData,
            phoneHash: hash
        )
    }

    private func loadUsernames(for ids: [UUID]) async {
        let missing = Array(Set(ids.filter { usernames[$0] == nil }))
        guard !missing.isEmpty else { return }
        do {
            let profiles: [Profile] = try await supabase
                .from("profiles")
                .select("id, username, phone_last4")
                .in("id", values: missing)
                .execute()
                .value
            for profile in profiles {
                usernames[profile.id] = profile.username
            }
        } catch {
            print("loadUsernames failed: \(error)")
        }
    }

    /// Mirror accepted threads into the local store so they render, sort and
    /// count unread exactly like every other conversation.
    private func syncLocalConversations(myUserID: UUID, contacts: ContactsService, context: ModelContext) {
        for thread in visibleThreads(myUserID: myUserID) {
            let peer = thread.peerID(me: myUserID)
            let username = usernames[peer] ?? "Someone"
            let name = displayName(for: peer, username: username)

            let conversation = ConversationStore.conversation(
                forRoomKey: thread.roomKey,
                title: name,
                kind: .text,
                myHandle: username,
                ttl: .forever,
                context: context,
                scope: .contact
            )
            conversation.peerUserID = peer.uuidString
            conversation.peerUsername = username
        }
    }

    /// Address-book name when the number is saved, app username otherwise.
    func displayName(for userID: UUID, username: String) -> String {
        guard let hash = hashByUser[userID], let entry = contactsByHash[hash] else { return username }
        return entry.name
    }

    // MARK: - Opening chats

    enum RequestAction: String {
        case accept
        case ignore
        case block
    }

    /// Open (or reuse) the 1:1 room with `person` and return the local
    /// conversation to route into.
    func openChat(
        with person: DirectoryPerson,
        myUserID: UUID,
        myUsername: String,
        context: ModelContext
    ) async -> Conversation? {
        nonisolated struct Params: Encodable, Sendable {
            let p_peer_id: String
        }

        do {
            let rows: [DirectRoomHandle] = try await supabase
                .rpc("open_direct_room", params: Params(p_peer_id: person.userID.uuidString))
                .execute()
                .value

            guard let handle = rows.first else {
                errorMessage = "Couldn't start that chat."
                return nil
            }

            usernames[person.userID] = person.username
            hashByUser[person.userID] = person.phoneHash

            let conversation = ConversationStore.conversation(
                forRoomKey: handle.roomKey,
                title: person.displayName,
                kind: .text,
                myHandle: myUsername,
                ttl: .forever,
                context: context,
                scope: .contact
            )
            conversation.peerUserID = person.userID.uuidString
            conversation.peerUsername = person.username
            return conversation
        } catch {
            print("openChat failed: \(error)")
            errorMessage = "Couldn't start that chat."
            return nil
        }
    }

    /// Accept, ignore or block an incoming request.
    func resolve(
        thread: DirectThread,
        action: RequestAction,
        myUserID: UUID,
        context: ModelContext
    ) async {
        nonisolated struct Params: Encodable, Sendable {
            let p_room_id: String
            let p_action: String
        }

        do {
            _ = try await supabase
                .rpc("resolve_direct_request", params: Params(
                    p_room_id: thread.roomId.uuidString,
                    p_action: action.rawValue
                ))
                .execute()

            if let index = threads.firstIndex(where: { $0.roomId == thread.roomId }) {
                let updated = DirectThread(
                    roomId: thread.roomId,
                    userLow: thread.userLow,
                    userHigh: thread.userHigh,
                    initiatorId: thread.initiatorId,
                    status: action == .accept ? DirectThreadStatus.accepted.rawValue : action.rawValue,
                    createdAt: thread.createdAt
                )
                threads[index] = updated
            }

            requests.removeAll { $0.thread.roomId == thread.roomId }

            if action == .accept {
                let peer = thread.peerID(me: myUserID)
                let username = usernames[peer] ?? "Someone"
                let conversation = ConversationStore.conversation(
                    forRoomKey: thread.roomKey,
                    title: displayName(for: peer, username: username),
                    kind: .text,
                    myHandle: username,
                    ttl: .forever,
                    context: context,
                    scope: .contact
                )
                conversation.peerUserID = peer.uuidString
                conversation.peerUsername = username
            } else {
                // Drop the local mirror so an ignored thread leaves the list.
                ConversationStore.delete(roomKey: thread.roomKey, context: context)
            }
        } catch {
            print("resolveRequest failed: \(error)")
            errorMessage = "Couldn't update that request."
        }
    }

    /// Clear everything held for the signed-out user.
    func reset() {
        threads = []
        matches = []
        requests = []
        previews = [:]
        usernames = [:]
        contactsByHash = [:]
        hashByUser = [:]
        lastSyncedAt = nil
    }
}
