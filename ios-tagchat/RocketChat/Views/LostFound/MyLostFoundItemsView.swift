//
//  MyLostFoundItemsView.swift
//  RocketChat
//
//  Everything the user has posted to Lost & Found, in one place to manage.
//

import SwiftUI
import SwiftData
import CoreLocation

struct MyLostFoundItemsView: View {
    @Binding var route: Conversation?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(LostFoundService.self) private var lostFound
    @Environment(LocationService.self) private var location
    @Environment(AuthService.self) private var auth
    @Environment(IdentityStore.self) private var identity

    @State private var selectedItem: LostFoundItem?

    private var origin: CLLocationCoordinate2D? {
        location.lastLocation?.coordinate
    }

    private var mine: [LostFoundItem] {
        lostFound.myItems(userID: auth.userID)
    }

    private var active: [LostFoundItem] {
        mine.filter { !$0.itemStatus.isResolved }
    }

    private var resolved: [LostFoundItem] {
        mine.filter { $0.itemStatus.isResolved }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                if mine.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if !active.isEmpty {
                                SectionLabel("Still open")
                                    .padding(.horizontal, 16)

                                ForEach(active) { item in
                                    card(for: item)
                                }
                            }

                            if !resolved.isEmpty {
                                SectionLabel("Resolved")
                                    .padding(.horizontal, 16)
                                    .padding(.top, active.isEmpty ? 0 : 8)

                                ForEach(resolved) { item in
                                    card(for: item)
                                }
                            }
                        }
                        .padding(.top, 12)
                        .padding(.bottom, 28)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .navigationTitle("My items")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .sheet(item: $selectedItem) { item in
                LostFoundDetailSheet(
                    item: item,
                    distance: lostFound.distanceLabel(to: item, from: origin),
                    onOpenThread: { contact in openThread(for: item, with: contact) }
                )
            }
        }
        .preferredColorScheme(.dark)
        .task { await lostFound.load(silent: true) }
    }

    private func card(for item: LostFoundItem) -> some View {
        LostFoundCard(
            item: item,
            distance: lostFound.distanceLabel(to: item, from: origin)
        ) {
            selectedItem = item
        }
        .padding(.horizontal, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(Theme.accent)
            Text("You haven't posted anything")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("Anything you lose or find will show up here so you can manage it.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    /// The author addresses a specific person who already reached out — that room
    /// key is derivable, so no server round trip is needed.
    private func openThread(for item: LostFoundItem, with contact: LostFoundContact?) {
        guard let contact, let userID = auth.userID, item.authorId == userID else { return }

        let conversation = ConversationStore.conversation(
            forRoomKey: item.roomKey(forReplier: contact.userId),
            title: item.title,
            kind: .text,
            myHandle: auth.profile?.username ?? identity.handle,
            ttl: .forever,
            context: modelContext
        )
        selectedItem = nil
        route = conversation
        dismiss()
    }
}
