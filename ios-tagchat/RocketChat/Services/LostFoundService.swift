//
//  LostFoundService.swift
//  RocketChat
//
//  The Lost & Found board: posting items, contacting the other side, and the
//  two-sided return handshake.
//

import Foundation
import CoreLocation
import Supabase

@Observable
@MainActor
final class LostFoundService {
    private(set) var items: [LostFoundItem] = []
    private(set) var isLoading: Bool = false
    private(set) var isBusy: Bool = false

    /// Stage of the in-flight publish, driving the composer's progress ring.
    private(set) var uploadPhase: PhotoUploadPhase = .idle

    /// People who have been in touch about an item, keyed by item id. Only ever
    /// populated for items the caller posted — RLS hides everyone else's.
    private(set) var contacts: [UUID: [LostFoundContact]] = [:]

    var errorMessage: String?

    private var channel: RealtimeChannelV2?
    private var listenerTask: Task<Void, Never>?
    private var photoURLCache: [String: URL] = [:]

    // MARK: - Reads

    /// Items inside the user's visibility radius, freshest first.
    ///
    /// Nothing here expires on a timer, so resolved posts are filtered out by
    /// default instead — the board stays useful without erasing history.
    func visibleItems(
        from origin: CLLocationCoordinate2D?,
        radius: DropRadius,
        filter: LostFoundFilter = .all,
        includeResolved: Bool = false
    ) -> [LostFoundItem] {
        var pool = items

        if !includeResolved {
            pool = pool.filter { !$0.itemStatus.isResolved }
        }

        if let kind = filter.kind {
            pool = pool.filter { $0.itemKind == kind }
        }

        guard let origin, let limit = radius.metres else { return pool }

        let here = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
        return pool.filter { item in
            let there = CLLocation(latitude: item.lat, longitude: item.lng)
            return here.distance(from: there) <= limit
        }
    }

    /// Unresolved items nearby — the count shown on the Lost & Found side of the
    /// Drops toggle.
    func openCount(from origin: CLLocationCoordinate2D?, radius: DropRadius) -> Int {
        visibleItems(from: origin, radius: radius).count
    }

    /// Everything the caller posted, newest first, resolved included.
    func myItems(userID: UUID?) -> [LostFoundItem] {
        guard let userID else { return [] }
        return items.filter { $0.authorId == userID }
    }

    /// Items where the caller is the named counterpart on a pending return, so
    /// the handshake is waiting on them.
    func awaitingMyConfirmation(userID: UUID?) -> [LostFoundItem] {
        guard let userID else { return [] }
        return items.filter {
            $0.itemStatus == .pendingReturn && $0.returnCounterpartId == userID
        }
    }

    func distanceLabel(to item: LostFoundItem, from origin: CLLocationCoordinate2D?) -> String? {
        guard let origin else { return nil }
        let here = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
        let there = CLLocation(latitude: item.lat, longitude: item.lng)
        let metres = here.distance(from: there)

        if Locale.current.measurementSystem == .us {
            let miles = metres / 1_609.344
            if miles < 0.1 { return "Right here" }
            return String(format: "%.1f mi away", miles)
        }

        if metres < 1_000 { return "\(Int(metres.rounded())) m away" }
        return String(format: "%.1f km away", metres / 1_000)
    }

    func load(silent: Bool = false) async {
        if !silent { isLoading = true }
        defer { if !silent { isLoading = false } }

        do {
            items = try await supabase
                .from("lost_found_items")
                .select(LostFoundItem.columns)
                .order("created_at", ascending: false)
                .limit(300)
                .execute()
                .value
        } catch {
            print("LostFoundService.load failed: \(error)")
            errorMessage = "Couldn't load the Lost & Found board."
        }
    }

    // MARK: - Posting

    /// Publish an item. The photo is stripped of metadata here rather than in the
    /// composer, so no future caller can accidentally skip the sanitiser.
    @discardableResult
    func createItem(
        authorID: UUID,
        kind: LostFoundKind,
        title: String,
        body: String?,
        photo: Data?,
        coordinate: CLLocationCoordinate2D
    ) async -> LostFoundItem? {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return nil }

        isBusy = true
        errorMessage = nil
        defer { isBusy = false }

        var photoPath: String?

        if let photo {
            uploadPhase = .preparing

            // Re-encoding a full-resolution photo takes long enough to hitch the
            // main thread, which would freeze the very progress ring reporting
            // it. Hand it to a background task instead.
            let clean = await Task.detached(priority: .userInitiated) {
                ImageSanitizer.sanitizedJPEG(from: photo)
            }.value

            guard let clean else {
                uploadPhase = .idle
                errorMessage = "That photo couldn't be read. Try picking another one."
                return nil
            }

            // Path is <user_id>/... so storage RLS can derive ownership from it.
            let path = "\(authorID.uuidString)/\(UUID().uuidString).jpg"
            uploadPhase = .uploading(0)

            do {
                try await uploadPhoto(data: clean, path: path)
                photoPath = path
                uploadPhase = .finishing
            } catch {
                print("lost & found photo upload failed: \(error)")
                uploadPhase = .idle
                errorMessage = "Couldn't upload that photo. Check your connection and try again."
                return nil
            }
        }

        uploadPhase = .publishing
        let trimmedBody = body?.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            let created: LostFoundItem = try await supabase
                .from("lost_found_items")
                .insert(LostFoundItemInsert(
                    authorId: authorID,
                    kind: kind.rawValue,
                    title: trimmedTitle,
                    body: (trimmedBody?.isEmpty ?? true) ? nil : trimmedBody,
                    photoPath: photoPath,
                    lat: coordinate.latitude,
                    lng: coordinate.longitude
                ))
                .select(LostFoundItem.columns)
                .single()
                .execute()
                .value

            items.insert(created, at: 0)
            uploadPhase = .done
            return created
        } catch {
            print("createItem failed: \(error)")
            uploadPhase = .idle
            // Don't leave the upload orphaned in storage if the row never landed.
            if let photoPath {
                try? await supabase.storage
                    .from("lost-found-photos")
                    .remove(paths: [photoPath])
            }
            errorMessage = "Couldn't publish your post. Try again."
            return nil
        }
    }

    /// Push the sanitised photo, reporting byte progress where possible.
    ///
    /// Goes through `StorageUploader` for real progress, falling back to the SDK
    /// when no access token is at hand — a post that publishes without a
    /// progress bar beats one that refuses to publish at all.
    private func uploadPhoto(data: Data, path: String) async throws {
        let token = try? await supabase.auth.session.accessToken

        guard let token else {
            uploadPhase = .finishing
            try await supabase.storage
                .from("lost-found-photos")
                .upload(path, data: data, options: FileOptions(contentType: "image/jpeg"))
            return
        }

        try await StorageUploader.upload(
            data: data,
            bucket: "lost-found-photos",
            path: path,
            contentType: "image/jpeg",
            accessToken: token,
            onProgress: { [weak self] fraction in
                Task { @MainActor in self?.advanceUpload(to: fraction) }
            }
        )
    }

    /// Only ever moves forward. A `URLSession` body retry restarts the byte
    /// count, and a bar that slides backwards reads as a bug rather than a retry.
    private func advanceUpload(to fraction: Double) {
        guard case .uploading(let current) = uploadPhase, fraction > current else { return }
        uploadPhase = .uploading(fraction)
    }

    /// Clear progress when the composer closes so a later post starts clean.
    func resetUploadProgress() {
        uploadPhase = .idle
    }

    // MARK: - Single item

    /// Fetch one item by id.
    ///
    /// Needed for shared links: the item may sit outside the viewer's visibility
    /// radius, be already resolved, or fall past the board's page limit, so it
    /// can't be assumed to be in `items`.
    func fetchItem(id: UUID) async -> LostFoundItem? {
        if let known = items.first(where: { $0.id == id }) { return known }

        do {
            let row: LostFoundItem = try await supabase
                .from("lost_found_items")
                .select(LostFoundItem.columns)
                .eq("id", value: id)
                .single()
                .execute()
                .value
            return row
        } catch {
            print("fetchItem failed: \(error)")
            return nil
        }
    }

    // MARK: - Photos

    /// Signed URL for an item's photo. The bucket is private, so every fetch goes
    /// through a short-lived signature rather than a public URL.
    func photoURL(for item: LostFoundItem) async -> URL? {
        guard let path = item.photoPath else { return nil }
        if let cached = photoURLCache[path] { return cached }

        do {
            let url = try await supabase.storage
                .from("lost-found-photos")
                .createSignedURL(path: path, expiresIn: 3_600)
            photoURLCache[path] = url
            return url
        } catch {
            print("photoURL failed: \(error)")
            return nil
        }
    }

    // MARK: - Contact

    /// Open (or reuse) the private thread between the caller and an item's
    /// author, returning the room key to bind a local conversation to.
    func openThread(item: LostFoundItem, userID: UUID) async -> String? {
        // The author already has one thread per person who reached out, so they
        // address a specific contact instead of opening a new one.
        guard item.authorId != userID else {
            errorMessage = "Pick who you want to talk to about this item."
            return nil
        }

        nonisolated struct Params: Encodable, Sendable {
            let p_item_id: String
        }

        isBusy = true
        defer { isBusy = false }

        do {
            let roomKey: String = try await supabase
                .rpc("open_lost_found_thread", params: Params(p_item_id: item.id.uuidString))
                .execute()
                .value

            await load(silent: true)
            return roomKey
        } catch {
            print("openThread failed: \(error)")
            errorMessage = Self.message(from: error)
            return nil
        }
    }

    /// Load the people who have contacted the author about an item.
    func loadContacts(for item: LostFoundItem) async {
        do {
            let replies: [LostFoundReplyRow] = try await supabase
                .from("lost_found_replies")
                .select("id, item_id, user_id, room_id, created_at")
                .eq("item_id", value: item.id)
                .order("created_at", ascending: true)
                .execute()
                .value

            guard !replies.isEmpty else {
                contacts[item.id] = []
                return
            }

            // lost_found_replies points at auth.users, so usernames need their
            // own read rather than a PostgREST embed.
            let ids = replies.map(\.userId.uuidString)
            let profiles: [Profile] = try await supabase
                .from("profiles")
                .select("id, username, phone_last4")
                .in("id", values: ids)
                .execute()
                .value

            let names = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0.username) })

            contacts[item.id] = replies.map { reply in
                LostFoundContact(
                    userId: reply.userId,
                    username: names[reply.userId] ?? "Someone",
                    contactedAt: reply.createdAt
                )
            }
        } catch {
            print("loadContacts failed: \(error)")
        }
    }

    // MARK: - Return handshake

    /// Propose that the item made it home. The author names the person they
    /// handed it to; anyone else is implicitly proposing against the author.
    @discardableResult
    func proposeReturn(item: LostFoundItem, counterpart: UUID?) async -> Bool {
        nonisolated struct Params: Encodable, Sendable {
            let p_item_id: String
            let p_counterpart_id: String?
        }

        return await call(
            "propose_lost_found_return",
            params: Params(
                p_item_id: item.id.uuidString,
                p_counterpart_id: counterpart?.uuidString
            )
        ) != nil
    }

    @discardableResult
    func confirmReturn(item: LostFoundItem) async -> Bool {
        await call("confirm_lost_found_return", params: ItemParams(p_item_id: item.id.uuidString)) != nil
    }

    @discardableResult
    func withdrawReturn(item: LostFoundItem) async -> Bool {
        await call("withdraw_lost_found_return", params: ItemParams(p_item_id: item.id.uuidString)) != nil
    }

    // MARK: - Author lifecycle

    @discardableResult
    func close(item: LostFoundItem) async -> Bool {
        await call("close_lost_found_item", params: ItemParams(p_item_id: item.id.uuidString)) != nil
    }

    @discardableResult
    func reopen(item: LostFoundItem) async -> Bool {
        await call("reopen_lost_found_item", params: ItemParams(p_item_id: item.id.uuidString)) != nil
    }

    /// Answer the "still looking?" nudge and reset the dormancy clock.
    @discardableResult
    func touch(item: LostFoundItem) async -> Bool {
        await call("touch_lost_found_item", params: ItemParams(p_item_id: item.id.uuidString)) != nil
    }

    // MARK: - Realtime

    /// Watch the board so a confirmation request lands without a manual reload.
    func startRealtime() async {
        guard channel == nil else { return }

        let channel = supabase.channel("lost-found")
        self.channel = channel

        let changes = channel.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "lost_found_items"
        )

        await channel.subscribe()

        // Realtime only signals "something changed" — the authoritative read goes
        // back through PostgREST, which decodes timestamps correctly for us.
        listenerTask = Task { [weak self] in
            for await _ in changes {
                await self?.load(silent: true)
            }
        }
    }

    func stopRealtime() {
        listenerTask?.cancel()
        listenerTask = nil

        if let channel {
            Task { await channel.unsubscribe() }
        }
        channel = nil
    }

    func reset() {
        stopRealtime()
        items = []
        contacts = [:]
        photoURLCache = [:]
        errorMessage = nil
    }

    // MARK: - Plumbing

    nonisolated private struct ItemParams: Encodable, Sendable {
        let p_item_id: String
    }

    /// Run one of the SECURITY DEFINER routines and fold the returned row back
    /// into local state.
    private func call<P: Encodable & Sendable>(_ routine: String, params: P) async -> LostFoundItem? {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }

        do {
            let updated: LostFoundItem = try await supabase
                .rpc(routine, params: params)
                .single()
                .execute()
                .value
            apply(updated)
            return updated
        } catch {
            print("\(routine) failed: \(error)")
            errorMessage = Self.message(from: error)
            return nil
        }
    }

    private func apply(_ item: LostFoundItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.insert(item, at: 0)
        }
    }

    /// The routines raise readable sentences, so surface those verbatim when we
    /// recognise them rather than flattening everything to one generic line.
    private static let knownMessages: [String] = [
        "That item is no longer listed",
        "You posted this item yourself",
        "You cannot contact this person",
        "This item is not open",
        "Pick who you handed it to",
        "That person has not been in touch about this item",
        "Start a conversation about this item first",
        "There is nothing to confirm on this item",
        "Only the other person can confirm this return",
        "There is no pending return on this item",
        "You are not part of this return",
        "Only the person who posted this can close it",
        "This item is already marked reunited",
        "Only the person who posted this can reopen it",
        "Only a closed item can be reopened",
    ]

    private static func message(from error: Error) -> String {
        let text = "\(error)"
        for candidate in knownMessages where text.contains(candidate) {
            return candidate + "."
        }
        return "Something went wrong. Try again."
    }
}
