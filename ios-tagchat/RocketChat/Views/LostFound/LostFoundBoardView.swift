//
//  LostFoundBoardView.swift
//  RocketChat
//
//  The Lost & Found side of the Drops tab: a map of nearby items over a
//  scrollable board of cards.
//

import SwiftUI
import SwiftData
import MapKit
import Combine

struct LostFoundBoardView: View {
    @Binding var route: Conversation?
    let onCompose: () -> Void

    @Environment(LostFoundService.self) private var lostFound
    @Environment(LocationService.self) private var location
    @Environment(DeepLinkRouter.self) private var deepLinks
    @Environment(AuthService.self) private var auth
    @Environment(IdentityStore.self) private var identity
    @Environment(\.modelContext) private var modelContext

    @AppStorage("lostFound.filter") private var filterRaw: String = LostFoundFilter.all.rawValue
    @AppStorage("lostFound.showResolved") private var showResolved: Bool = false

    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedItem: LostFoundItem?
    @State private var returnItem: LostFoundItem?
    @State private var nudgedItem: LostFoundItem?
    @State private var now: Date = .now
    @State private var isOpeningLink: Bool = false
    @State private var linkFailed: Bool = false

    private var filter: LostFoundFilter {
        LostFoundFilter(rawValue: filterRaw) ?? .all
    }

    private var origin: CLLocationCoordinate2D? {
        location.lastLocation?.coordinate
    }

    private var visible: [LostFoundItem] {
        lostFound.visibleItems(
            from: origin,
            radius: identity.dropRadius,
            filter: filter,
            includeResolved: showResolved
        )
    }

    /// Handshakes waiting on this user — the one thing worth interrupting them for.
    private var awaitingConfirmation: [LostFoundItem] {
        lostFound.awaitingMyConfirmation(userID: auth.userID)
    }

    /// The user's own posts that have gone quiet. Nothing auto-expires here, so
    /// this nudge is what keeps the board from silting up.
    private var dormant: [LostFoundItem] {
        lostFound.myItems(userID: auth.userID).filter { $0.isDormant(now: now) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                map
                    .frame(height: 220)
                    .clipShape(.rect(cornerRadius: 20))
                    .padding(.horizontal, 16)

                filterRow

                ForEach(awaitingConfirmation) { item in
                    ConfirmationBanner(item: item) { returnItem = item }
                        .padding(.horizontal, 16)
                }

                ForEach(dormant) { item in
                    DormantNudge(item: item) { nudgedItem = item }
                        .padding(.horizontal, 16)
                }

                if visible.isEmpty {
                    EmptyLostFoundState(
                        radius: identity.dropRadius,
                        filter: filter,
                        onCompose: onCompose
                    )
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(visible) { item in
                            LostFoundCard(
                                item: item,
                                distance: lostFound.distanceLabel(to: item, from: origin),
                                now: now
                            ) {
                                selectedItem = item
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
        .refreshable { await lostFound.load() }
        .sheet(item: $selectedItem) { item in
            LostFoundDetailSheet(
                item: item,
                distance: lostFound.distanceLabel(to: item, from: origin),
                onOpenThread: { contact in openThread(for: item, with: contact) }
            )
        }
        .sheet(item: $returnItem) { item in
            LostFoundReturnSheet(item: item)
        }
        .confirmationDialog(
            "Still looking?",
            isPresented: Binding(
                get: { nudgedItem != nil },
                set: { if !$0 { nudgedItem = nil } }
            ),
            titleVisibility: .visible,
            presenting: nudgedItem
        ) { item in
            Button("Yes, keep it up") {
                Task { await lostFound.touch(item: item) }
            }
            Button("Close this post", role: .destructive) {
                Task { await lostFound.close(item: item) }
            }
            Button("Not now", role: .cancel) {}
        } message: { item in
            Text("\"\(item.title)\" has been quiet for a while. Keeping it up refreshes it on the board.")
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { stamp in
            now = stamp
        }
        // Keyed on the pending link so it resolves both on first appearance
        // (cold launch) and when a new link arrives with the app already open.
        .task(id: deepLinks.pending) { await openPendingLink() }
        .overlay {
            if isOpeningLink {
                LinkResolvingOverlay()
            }
        }
        .alert("That post isn't available", isPresented: $linkFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("It may have been taken down by the person who posted it.")
        }
    }

    // MARK: - Deep links

    /// Open the item a shared link points at.
    ///
    /// The item is fetched by id rather than looked up on the board: a shared
    /// post can easily sit outside the viewer's visibility radius or already be
    /// resolved, in which case it isn't in the local list at all.
    private func openPendingLink() async {
        guard
            let pending = deepLinks.pending,
            case .lostFoundItem(let id) = pending
        else { return }

        // Consume first so a failed lookup doesn't retry on every redraw.
        deepLinks.clear(pending)

        if let local = lostFound.items.first(where: { $0.id == id }) {
            selectedItem = local
            return
        }

        isOpeningLink = true
        let fetched = await lostFound.fetchItem(id: id)
        isOpeningLink = false

        guard let fetched else {
            linkFailed = true
            return
        }
        selectedItem = fetched
    }

    // MARK: - Map

    private var map: some View {
        Map(position: $cameraPosition) {
            UserAnnotation()

            ForEach(Array(visible.enumerated()), id: \.element.id) { index, item in
                Annotation(
                    item.title,
                    coordinate: CLLocationCoordinate2D(latitude: item.lat, longitude: item.lng)
                ) {
                    LostFoundPin(
                        item: item,
                        distance: lostFound.distanceLabel(to: item, from: origin),
                        age: RelativeAge.compact(from: item.createdAt, now: now),
                        bounceDelay: staggerDelay(for: index)
                    ) {
                        selectedItem = item
                    }
                    .id(filter)
                }
            }
        }
        .mapStyle(.standard(elevation: .realistic))
    }

    /// Cascade the pin entrance without letting a busy board drag on.
    private func staggerDelay(for index: Int) -> Double {
        min(Double(index) * 0.035, 0.35)
    }

    // MARK: - Filters

    private var filterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LostFoundFilter.allCases) { option in
                    FilterChip(
                        title: option.title,
                        systemImage: option.kind?.systemImage,
                        tint: option.kind?.tint ?? Theme.accent,
                        isOn: filter == option
                    ) {
                        withAnimation(.spring(duration: 0.3)) { filterRaw = option.rawValue }
                    }
                }

                Divider()
                    .frame(height: 20)
                    .overlay(Theme.textTertiary.opacity(0.4))
                    .padding(.horizontal, 2)

                FilterChip(
                    title: "Resolved",
                    systemImage: showResolved ? "eye.fill" : "eye.slash.fill",
                    tint: Theme.cyan,
                    isOn: showResolved
                ) {
                    withAnimation(.spring(duration: 0.3)) { showResolved.toggle() }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Threads

    /// Open the private thread for this item and route into it.
    ///
    /// A finder reaching out goes through the server routine; the author picks a
    /// specific person who already contacted them, whose room key is derivable.
    private func openThread(for item: LostFoundItem, with contact: LostFoundContact?) {
        guard let userID = auth.userID else { return }

        Task {
            let roomKey: String?

            if let contact, item.authorId == userID {
                roomKey = item.roomKey(forReplier: contact.userId)
            } else {
                roomKey = await lostFound.openThread(item: item, userID: userID)
            }

            guard let roomKey else { return }

            let conversation = ConversationStore.conversation(
                forRoomKey: roomKey,
                title: item.title,
                kind: .text,
                myHandle: auth.profile?.username ?? identity.handle,
                // Lost & found threads outlive street drops — an item can take
                // weeks to find its way home.
                ttl: .forever,
                context: modelContext
            )
            selectedItem = nil
            route = conversation
        }
    }
}

// MARK: - Link resolving

/// Brief cover while a shared link is fetched, so a cold launch into an item
/// doesn't flash an empty board first.
private struct LinkResolvingOverlay: View {
    var body: some View {
        ZStack {
            Theme.background.opacity(0.8).ignoresSafeArea()

            VStack(spacing: 12) {
                ProgressView()
                    .tint(Theme.accent)
                Text("Opening post…")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(24)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .transition(.opacity)
    }
}

// MARK: - Pin

/// Rounded-square marker so lost & found reads apart from the circular street
/// drop and tag pins at a glance.
private struct LostFoundPin: View {
    let item: LostFoundItem
    let distance: String?
    let age: String?
    let bounceDelay: Double
    let onTap: () -> Void

    @State private var hasLanded: Bool = false

    private var kind: LostFoundKind { item.itemKind }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.background.opacity(0.85))
                        .frame(width: 40, height: 40)
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(kind.tint.opacity(0.22))
                        .frame(width: 40, height: 40)
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(kind.tint, lineWidth: 2)
                        .frame(width: 40, height: 40)
                    Image(systemName: kind.systemImage)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(kind.tint)
                }
                .overlay(alignment: .topTrailing) {
                    if item.itemStatus == .pendingReturn {
                        Image(systemName: "hourglass")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(Theme.background)
                            .padding(3)
                            .background(Theme.cyan, in: Circle())
                            .offset(x: 5, y: -5)
                    }
                }

                if hasLanded, distance != nil || age != nil {
                    VStack(spacing: 1) {
                        if let distance {
                            Text(distance)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        if let age {
                            HStack(spacing: 2) {
                                Image(systemName: "clock")
                                    .font(.system(size: 8))
                                Text(age)
                                    .font(.system(size: 9, weight: .medium))
                            }
                            .foregroundStyle(Theme.textTertiary)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Theme.background.opacity(0.82))
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
            }
            .scaleEffect(hasLanded ? 1 : 0.25)
            .opacity(hasLanded ? (item.itemStatus.isResolved ? 0.5 : 1) : 0)
        }
        .buttonStyle(.plain)
        .onAppear {
            withAnimation(
                .spring(response: 0.42, dampingFraction: 0.55).delay(bounceDelay)
            ) {
                hasLanded = true
            }
        }
    }
}

// MARK: - Banners

private struct ConfirmationBanner: View {
    let item: LostFoundItem
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "hand.raised.fingers.spread.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.background)
                    .frame(width: 34, height: 34)
                    .background(Theme.cyan, in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text("Did \"\(item.title)\" make it home?")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text("The other person says it did. Your confirmation closes it.")
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(12)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Theme.cyan.opacity(0.4), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct DormantNudge: View {
    let item: LostFoundItem
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Still looking for \"\(item.title)\"?")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text("It's been quiet for weeks.")
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                }

                Spacer(minLength: 0)
            }
            .padding(12)
            .background(
                Theme.surfaceElevated,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Empty state

private struct EmptyLostFoundState: View {
    let radius: DropRadius
    let filter: LostFoundFilter
    let onCompose: () -> Void

    private var headline: String {
        switch filter {
        case .all: return "Nothing lost, nothing found"
        case .lost: return "Nobody's missing anything here"
        case .found: return "No found items nearby"
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Theme.accentSoft)
                    .frame(width: 62, height: 62)
                Image(systemName: "shippingbox")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(Theme.accent)
            }

            Text(headline)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            Text("Post something you lost or something you picked up. Showing \(radius.title.lowercased()) — posts stay up until they're resolved.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            Button(action: onCompose) {
                Text("Post an item")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.background)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Theme.accentGradient, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
