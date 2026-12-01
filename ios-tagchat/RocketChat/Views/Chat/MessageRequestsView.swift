//
//  MessageRequestsView.swift
//  RocketChat
//
//  Triage for named chats opened by someone you've never talked to.
//

import SwiftUI
import SwiftData

struct MessageRequestsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthService.self) private var auth
    @Environment(DirectMessageService.self) private var directMessages

    @State private var busyRoomID: UUID?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                if directMessages.requests.isEmpty {
                    emptyState
                } else {
                    list
                }
            }
            .navigationTitle("Message Requests")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ForEach(directMessages.requests) { request in
                    RequestCard(
                        request: request,
                        isBusy: busyRoomID == request.thread.roomId,
                        onAccept: { resolve(request, .accept) },
                        onIgnore: { resolve(request, .ignore) },
                        onBlock: { resolve(request, .block) }
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "tray")
                .font(.system(size: 46, weight: .light))
                .foregroundStyle(Theme.accent)
            Text("No requests")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text("Messages from people you haven't\nchatted with show up here first.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private func resolve(_ request: MessageRequest, _ action: DirectMessageService.RequestAction) {
        guard let userID = auth.userID, busyRoomID == nil else { return }
        busyRoomID = request.thread.roomId

        Task {
            defer { busyRoomID = nil }
            await directMessages.resolve(
                thread: request.thread,
                action: action,
                myUserID: userID,
                context: modelContext
            )
            if directMessages.requests.isEmpty { dismiss() }
        }
    }
}

private struct RequestCard: View {
    let request: MessageRequest
    let isBusy: Bool
    var onAccept: () -> Void
    var onIgnore: () -> Void
    var onBlock: () -> Void

    @State private var showBlockConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ContactAvatar(
                    imageData: request.person?.imageData,
                    name: request.displayName,
                    tint: Theme.cyan,
                    size: 48
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(request.displayName)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text(request.person?.isSaved == true ? "In your contacts" : "Not in your contacts")
                        .font(.caption)
                        .foregroundStyle(request.person?.isSaved == true ? Theme.accent : Theme.textSecondary)
                }

                Spacer()

                if let created = request.thread.createdAt {
                    Text(created, format: .relative(presentation: .named))
                        .font(.caption2)
                        .foregroundStyle(Theme.textTertiary)
                }
            }

            if let preview = request.preview, !preview.isEmpty {
                Text(preview)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("They haven't written anything yet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textTertiary)
            }

            HStack(spacing: 10) {
                Button(action: onAccept) {
                    Text("Accept")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Button(action: onIgnore) {
                    Text("Ignore")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Button {
                    showBlockConfirm = true
                } label: {
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.danger)
                        .frame(width: 44)
                        .padding(.vertical, 11)
                        .background(Theme.danger.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .accessibilityLabel("Block \(request.displayName)")
            }
            .buttonStyle(.plain)
            .disabled(isBusy)
            .opacity(isBusy ? 0.5 : 1)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.05), lineWidth: 1)
        )
        .confirmationDialog(
            "Block \(request.displayName)?",
            isPresented: $showBlockConfirm,
            titleVisibility: .visible
        ) {
            Button("Block", role: .destructive, action: onBlock)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("They won't be able to message you again, and they won't be told.")
        }
    }
}
