//
//  TagMapView.swift
//  RocketChat
//

import SwiftUI
import SwiftData
import MapKit
import Combine

/// The Map tab. Plots every geotagged scan and lets the user jump into the
/// conversation attached to a tag. Shows scan activity counts.
struct TagMapView: View {
    /// What the map is currently plotting.
    private enum MapFilter: String, CaseIterable, Identifiable {
        case all, vehicles, users

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return "All"
            case .vehicles: return "Vehicles"
            case .users: return "Users"
            }
        }
    }

    /// Base imagery the map renders with.
    private enum MapStyleMode: String {
        case standard, satellite

        var next: MapStyleMode {
            self == .standard ? .satellite : .standard
        }

        var systemImage: String {
            switch self {
            case .standard: return "globe.americas.fill"
            case .satellite: return "map.fill"
            }
        }

        /// Describes what tapping will switch *to*, which is what the button means.
        var actionLabel: String {
            switch self {
            case .standard: return "Switch to satellite view"
            case .satellite: return "Switch to standard map"
            }
        }
    }

    @Environment(LocationService.self) private var location
    @Environment(DropService.self) private var dropService
    @Environment(LostFoundService.self) private var lostFound
    @Environment(DeepLinkRouter.self) private var deepLinks
    @Environment(IdentityStore.self) private var identity
    @Environment(AuthService.self) private var auth
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ScannedTag.createdAt, order: .reverse)
    private var tags: [ScannedTag]

    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedTag: ScannedTag?
    @State private var selectedDrop: Drop?
    @State private var selectedItem: LostFoundItem?
    @State private var filter: MapFilter = .all
    @State private var isOpeningThread: Bool = false
    @State private var hasCenteredOnUser: Bool = false
    @State private var isLocating: Bool = false
    /// Ticks once a minute so the age labels under each pin stay accurate
    /// while the map is left open.
    @State private var now: Date = .now
    @AppStorage("map.styleMode") private var mapStyleModeRaw: String = MapStyleMode.standard.rawValue
    @State private var isConfirmingShare: Bool = false
    @State private var isPresentingShareSheet: Bool = false

    /// Conversation the user chose to open from a tag callout.
    @Binding var route: Conversation?

    private var geotaggedTags: [ScannedTag] {
        guard filter != .users else { return [] }
        return tags.filter { $0.coordinate != nil }
    }

    private var visibleDrops: [Drop] {
        guard filter != .vehicles else { return [] }
        return dropService.visibleDrops(
            from: location.lastLocation?.coordinate,
            radius: identity.dropRadius
        )
    }

    /// Lost & found posts are people-generated, so they ride along with the
    /// "users" side of the filter rather than the vehicle side.
    private var visibleLostFound: [LostFoundItem] {
        guard filter != .vehicles else { return [] }
        return lostFound.visibleItems(
            from: location.lastLocation?.coordinate,
            radius: identity.dropRadius
        )
    }

    private var isEmpty: Bool {
        geotaggedTags.isEmpty && visibleDrops.isEmpty && visibleLostFound.isEmpty
    }

    private var mapStyleMode: MapStyleMode {
        MapStyleMode(rawValue: mapStyleModeRaw) ?? .standard
    }

    private var mapStyle: MapStyle {
        switch mapStyleMode {
        case .standard:
            return .standard(elevation: .realistic)
        case .satellite:
            // Hybrid rather than pure imagery: without road and place labels the
            // satellite view is hard to orient a plate sighting against.
            return .hybrid(elevation: .realistic)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                map
                overlayControls
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .sheet(item: $selectedTag) { tag in
                TagDetailSheet(tag: tag) {
                    if let conversation = tag.conversation {
                        selectedTag = nil
                        route = conversation
                    }
                }
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $selectedDrop) { drop in
                DropDetailSheet(
                    drop: drop,
                    distance: dropService.distanceLabel(to: drop, from: location.lastLocation?.coordinate),
                    isBusy: isOpeningThread,
                    onReply: { openThread(for: drop) }
                )
                .presentationDetents([.height(400)])
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $selectedItem) { item in
                LostFoundDetailSheet(
                    item: item,
                    distance: lostFound.distanceLabel(
                        to: item,
                        from: location.lastLocation?.coordinate
                    ),
                    onOpenThread: { contact in openLostFoundThread(for: item, with: contact) }
                )
            }
            .alert(
                isCenteredOnUser ? "Share your location?" : "Share this map spot?",
                isPresented: $isConfirmingShare
            ) {
                Button("Cancel", role: .cancel) {}
                Button("Share") { isPresentingShareSheet = true }
            } message: {
                Text(shareConfirmationMessage)
            }
            .sheet(isPresented: $isPresentingShareSheet) {
                ShareSheet(items: [shareURL])
            }
        }
        .preferredColorScheme(.dark)
        .task {
            location.refresh()
            await dropService.load()
            await lostFound.load()
        }
        .onChange(of: location.lastLocation) { _, newLocation in
            guard let coordinate = newLocation?.coordinate, !hasCenteredOnUser else { return }
            centerOnUser(coordinate: coordinate)
            hasCenteredOnUser = true
        }
        .task(id: deepLinks.pending) { openPendingLink() }
    }

    // MARK: - Overlay

    private var overlayControls: some View {
        ZStack {
            // Top: filter menu
            VStack {
                HStack {
                    filterMenu
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                Spacer()
            }

            // Center: empty state
            if isEmpty {
                EmptyMapState(filter: filter.title)
            }

            // Bottom-right: share + locate
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 12) {
                        mapStyleButton
                        shareButton
                        locateButton
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 36)
                }
            }
        }
    }

    // MARK: - Filter Menu

    private var filterMenu: some View {
        Menu {
            Picker("Filter", selection: $filter) {
                Label("All Tags", systemImage: "tag.fill").tag(MapFilter.all)
                Label("Vehicles", systemImage: "car.fill").tag(MapFilter.vehicles)
                Label("Users", systemImage: "mappin.and.ellipse").tag(MapFilter.users)
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .font(.system(size: 14))
                Text(filter.title)
                    .font(.subheadline.weight(.semibold))
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(Theme.textSecondary.opacity(0.2), lineWidth: 0.5)
            )
        }
    }

    // MARK: - Map Style Button

    private var mapStyleButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                mapStyleModeRaw = mapStyleMode.next.rawValue
            }
        } label: {
            Image(systemName: mapStyleMode.systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(mapStyleMode == .satellite ? Theme.cyan : Theme.textPrimary)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(
                            mapStyleMode == .satellite
                                ? Theme.cyan.opacity(0.5)
                                : Theme.textSecondary.opacity(0.3),
                            lineWidth: 1
                        )
                )
                .contentTransition(.symbolEffect(.replace))
        }
        .sensoryFeedback(.selection, trigger: mapStyleModeRaw)
        .accessibilityLabel(mapStyleMode.actionLabel)
    }

    // MARK: - Share Button

    private var shareButton: some View {
        Button {
            isConfirmingShare = true
        } label: {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(Theme.textSecondary.opacity(0.3), lineWidth: 1)
                )
        }
        .accessibilityLabel("Share this location")
    }

    /// Spells out the exact coordinates leaving the device, and warns when the
    /// map is sitting on the user's own position — that is the case where an
    /// accidental tap actually exposes where they are.
    private var shareConfirmationMessage: String {
        let center = shareCoordinate
        let place = center.map {
            String(format: "%.4f, %.4f", $0.latitude, $0.longitude)
        } ?? "the current map view"

        if isCenteredOnUser {
            return """
            This link opens the map at \(place) — your current location. \
            Anyone you send it to, or anyone they forward it to, can see where you are.
            """
        }

        return """
        This link opens the map at \(place). \
        Anyone you send it to, or anyone they forward it to, can open that spot.
        """
    }

    private var shareCoordinate: CLLocationCoordinate2D? {
        cameraPosition.camera?.centerCoordinate ?? location.lastLocation?.coordinate
    }

    /// True when the map centre sits within ~150m of the user, i.e. the link
    /// would effectively broadcast their own position.
    private var isCenteredOnUser: Bool {
        guard
            let center = shareCoordinate,
            let me = location.lastLocation?.coordinate
        else { return false }

        let a = CLLocation(latitude: center.latitude, longitude: center.longitude)
        let b = CLLocation(latitude: me.latitude, longitude: me.longitude)
        return a.distance(from: b) < 150
    }

    private var shareURL: URL {
        let center = cameraPosition.camera?.centerCoordinate
            ?? location.lastLocation?.coordinate
        let distance = cameraPosition.camera?.distance ?? 1200

        guard let center else {
            return URL(string: "\(DeepLink.scheme)://map")!
        }

        return DeepLink.mapSpot(
            latitude: center.latitude,
            longitude: center.longitude,
            distance: distance
        ).url
    }

    // MARK: - Locate Button

    private var locateButton: some View {
        Button(action: locateMe) {
            Image(systemName: isLocating ? "location.fill" : "location")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 48, height: 48)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(Theme.accent.opacity(0.4), lineWidth: 1)
                )
                .shadow(color: Theme.accent.opacity(0.25), radius: 8, y: 2)
        }
        .accessibilityLabel("Locate me")
    }

    // MARK: - Map

    private var map: some View {
        Map(position: $cameraPosition) {
            // Pulsing user location dot
            if let userCoord = location.lastLocation?.coordinate {
                Annotation("Your location", coordinate: userCoord) {
                    PulsingUserDot()
                }
            }

            // Scanned tag pins
            ForEach(Array(geotaggedTags.enumerated()), id: \.element.id) { index, tag in
                if let coordinate = tag.coordinate {
                    Annotation(tag.maskedCode, coordinate: coordinate) {
                        Button {
                            selectedTag = tag
                        } label: {
                            PinView(
                                systemImage: tag.kind.systemImage,
                                tint: tag.kind.tint,
                                distanceText: distanceText(to: coordinate),
                                ageText: ageText(for: tag.createdAt),
                                opacity: 1,
                                bounceDelay: staggerDelay(for: index)
                            )
                        }
                        .buttonStyle(.plain)
                        // Rebuilding identity on a filter switch replays the
                        // entrance for the whole set rather than silently
                        // swapping pins underneath the user.
                        .id(filter)
                    }
                }
            }

            // Lost & found pins
            ForEach(Array(visibleLostFound.enumerated()), id: \.element.id) { index, item in
                Annotation(
                    item.title,
                    coordinate: CLLocationCoordinate2D(latitude: item.lat, longitude: item.lng)
                ) {
                    Button {
                        selectedItem = item
                    } label: {
                        PinView(
                            systemImage: item.itemKind.systemImage,
                            tint: item.itemKind.tint,
                            distanceText: distanceText(
                                to: CLLocationCoordinate2D(latitude: item.lat, longitude: item.lng)
                            ),
                            ageText: ageText(for: item.createdAt),
                            opacity: item.itemStatus == .pendingReturn ? 0.7 : 1,
                            bounceDelay: staggerDelay(for: index)
                        )
                    }
                    .buttonStyle(.plain)
                    .id(filter)
                }
            }

            // Street drop pins
            ForEach(Array(visibleDrops.enumerated()), id: \.element.id) { index, drop in
                Annotation(
                    drop.title,
                    coordinate: CLLocationCoordinate2D(latitude: drop.lat, longitude: drop.lng)
                ) {
                    Button {
                        selectedDrop = drop
                    } label: {
                        PinView(
                            systemImage: drop.dropCategory.systemImage,
                            tint: drop.dropCategory.tint,
                            distanceText: distanceText(
                                to: CLLocationCoordinate2D(latitude: drop.lat, longitude: drop.lng)
                            ),
                            ageText: ageText(for: drop.createdAt),
                            opacity: drop.isExpired ? 0.35 : 1,
                            bounceDelay: staggerDelay(for: index)
                        )
                    }
                    .buttonStyle(.plain)
                    .id(filter)
                }
            }
        }
        .mapStyle(mapStyle)
        .ignoresSafeArea(edges: .bottom)
        .onReceive(
            Timer.publish(every: 60, on: .main, in: .common).autoconnect()
        ) { tick in
            now = tick
        }
    }

    /// Cascade the entrance across a batch, but cap the tail so a dense map
    /// still finishes settling quickly.
    private func staggerDelay(for index: Int) -> Double {
        min(Double(index) * 0.035, 0.35)
    }

    // MARK: - Age

    /// Compact age of a pin ("now", "12m", "3h", "2d"). Returns `nil` when the
    /// record carries no timestamp so the label is simply omitted.
    private func ageText(for date: Date?) -> String? {
        guard let date else { return nil }

        let seconds = now.timeIntervalSince(date)
        // Clock skew between device and server can put a record slightly in
        // the future; treat that as fresh rather than rendering "-1m".
        guard seconds > 60 else { return "now" }

        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(minutes)m" }

        let hours = minutes / 60
        if hours < 24 { return "\(hours)h" }

        let days = hours / 24
        if days < 7 { return "\(days)d" }

        let weeks = days / 7
        if weeks < 5 { return "\(weeks)w" }

        return "\(max(days / 30, 1))mo"
    }

    // MARK: - Distance

    /// Formats the distance from the user to a coordinate, choosing miles or
    /// kilometres based on the device locale.
    private func distanceText(to coordinate: CLLocationCoordinate2D) -> String? {
        guard let origin = location.lastLocation?.coordinate else { return nil }
        let here = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
        let there = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return formatDistance(here.distance(from: there))
    }

    private func formatDistance(_ meters: Double) -> String {
        let useMiles = Locale.current.measurementSystem != .metric

        if useMiles {
            let miles = meters / 1609.344
            if miles < 0.1 {
                return "\(Int(meters.rounded())) m"
            }
            return String(format: "%.1f mi", miles)
        } else {
            if meters < 1000 {
                return "\(Int(meters.rounded())) m"
            }
            return String(format: "%.1f km", meters / 1000)
        }
    }

    // MARK: - Deep links

    /// Jump to the spot a shared map link points at.
    private func openPendingLink() {
        guard
            let pending = deepLinks.pending,
            case .mapSpot(let latitude, let longitude, let distance) = pending
        else { return }

        deepLinks.clear(pending)

        // Suppress the first-fix auto-centre, which would otherwise yank the
        // camera off the shared spot the moment a location arrives.
        hasCenteredOnUser = true

        withAnimation(.easeInOut(duration: 0.6)) {
            cameraPosition = .camera(MapCamera(
                centerCoordinate: CLLocationCoordinate2D(
                    latitude: latitude,
                    longitude: longitude
                ),
                distance: distance
            ))
        }
    }

    // MARK: - Actions

    /// Open (or reuse) the confidential thread for a drop and route into it.
    private func openThread(for drop: Drop) {
        guard let userID = auth.userID else { return }
        isOpeningThread = true

        Task {
            defer { isOpeningThread = false }
            guard let roomKey = await dropService.openReplyThread(drop: drop, userID: userID) else { return }

            let conversation = ConversationStore.conversation(
                forRoomKey: roomKey,
                title: drop.title,
                kind: .text,
                myHandle: auth.profile?.username ?? identity.handle,
                ttl: identity.defaultTTL,
                context: modelContext
            )
            selectedDrop = nil
            route = conversation
        }
    }

    /// Open the private thread for a lost & found item and route into it.
    ///
    /// A finder reaching out goes through the server routine; the author instead
    /// addresses someone who already contacted them, whose room key is derivable.
    private func openLostFoundThread(for item: LostFoundItem, with contact: LostFoundContact?) {
        guard let userID = auth.userID else { return }
        isOpeningThread = true

        Task {
            defer { isOpeningThread = false }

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

    private func centerOnUser(coordinate: CLLocationCoordinate2D, heading: CLLocationDirection? = nil) {
        let resolvedHeading = heading ?? 0
        withAnimation(.easeInOut(duration: 0.6)) {
            cameraPosition = .camera(MapCamera(
                centerCoordinate: coordinate,
                distance: 1200,
                heading: resolvedHeading
            ))
        }
    }

    private func locateMe() {
        isLocating = true
        location.refresh()
        if let coordinate = location.lastLocation?.coordinate {
            centerOnUser(coordinate: coordinate, heading: location.lastHeading)
            isLocating = false
        } else {
            Task {
                try? await Task.sleep(for: .seconds(1))
                if let coordinate = location.lastLocation?.coordinate {
                    centerOnUser(coordinate: coordinate, heading: location.lastHeading)
                }
                isLocating = false
            }
        }
    }
}

// MARK: - Pulsing User Dot

private struct PulsingUserDot: View {
    @State private var animate = false

    var body: some View {
        ZStack {
            // Expanding pulse ring
            Circle()
                .fill(Theme.cyan.opacity(0.2))
                .frame(width: animate ? 40 : 14, height: animate ? 40 : 14)
                .opacity(animate ? 0 : 0.7)

            // Solid dot with white border (Apple-style)
            Circle()
                .fill(Theme.cyan)
                .frame(width: 14, height: 14)
                .overlay(
                    Circle()
                        .stroke(.white, lineWidth: 2.5)
                )
                .shadow(color: Theme.cyan.opacity(0.5), radius: 4)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.8).repeatForever(autoreverses: false)) {
                animate = true
            }
        }
    }
}

// MARK: - Pin View

private struct PinView: View {
    let systemImage: String
    let tint: Color
    let distanceText: String?
    let ageText: String?
    let opacity: Double
    /// Stagger offset so a batch of pins cascades in instead of popping at once.
    var bounceDelay: Double = 0

    @State private var hasLanded: Bool = false

    private var hasLabel: Bool {
        distanceText != nil || ageText != nil
    }

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(Theme.background.opacity(0.85))
                    .frame(width: 34, height: 34)
                Circle()
                    .strokeBorder(tint, lineWidth: 2)
                    .frame(width: 34, height: 34)
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(tint)
            }
            if hasLabel {
                VStack(spacing: 1) {
                    if let distanceText {
                        Text(distanceText)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    if let ageText {
                        // The clock glyph keeps "12m" from reading as a
                        // distance unit next to "2.3 mi" above it.
                        HStack(spacing: 2) {
                            Image(systemName: "clock")
                                .font(.system(size: 8, weight: .semibold))
                            Text(ageText)
                                .font(.system(size: 9, weight: .medium))
                        }
                        .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )
                // The label catches up after the marker has settled.
                .opacity(hasLanded ? 1 : 0)
            }
        }
        // Scale from the marker's map point so it reads as dropping onto place.
        .scaleEffect(hasLanded ? 1 : 0.25, anchor: .center)
        .opacity(hasLanded ? opacity : 0)
        .onAppear {
            // A low damping ratio gives the slight overshoot that reads as a bounce.
            withAnimation(.spring(response: 0.42, dampingFraction: 0.55).delay(bounceDelay)) {
                hasLanded = true
            }
        }
    }
}

// MARK: - Tag Detail Sheet

private struct TagDetailSheet: View {
    let tag: ScannedTag
    var onOpenChat: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(tag.kind.tint.opacity(0.18))
                        .frame(width: 56, height: 56)
                    Image(systemName: tag.kind.systemImage)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(tag.kind.tint)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(tag.maskedCode)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(tag.placeName ?? tag.kind.title)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
            }

            // Activity feed
            HStack(spacing: 8) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.caption)
                Text(tag.activityLabel)
                    .font(.caption.weight(.medium))
                Spacer()
                Text("Scanned \(tag.createdAt, format: .relative(presentation: .named))")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }
            .foregroundStyle(tag.scanCount > 1 ? Theme.accent : Theme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                tag.scanCount > 1 ? Theme.accentSoft : Theme.surfaceElevated,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )

            Button(action: onOpenChat) {
                Label("Open Anonymous Chat", systemImage: "bubble.left.fill")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Theme.surface)
    }
}

// MARK: - Empty State

private struct EmptyMapState: View {
    let filter: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "mappin.slash")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(Theme.accent)
            Text("Nothing to show here")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text("Geotagged scans and nearby street drops appear on this map.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal)
    }
}
