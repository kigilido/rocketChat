//
//  NewDirectChatView.swift
//  RocketChat
//
//  Start a named 1:1 chat: pick someone from the address book who already has an
//  account, or look anyone up by phone number.
//

import SwiftUI
import SwiftData
import UIKit

struct NewDirectChatView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AuthService.self) private var auth
    @Environment(ContactsService.self) private var contacts
    @Environment(DirectMessageService.self) private var directMessages

    @State private var search: String = ""
    @State private var numberResult: DirectoryPerson?
    @State private var numberMiss: Bool = false
    @State private var isSearchingNumber: Bool = false
    @State private var isOpening: Bool = false

    /// Called with the local conversation once a chat has been opened.
    var onOpen: (Conversation) -> Void

    /// True when the query looks like the user is typing a phone number.
    private var isNumberQuery: Bool {
        let digits = search.filter(\.isNumber)
        return digits.count >= 6 && !search.contains(where: { $0.isLetter })
    }

    private var onAppMatches: [DirectoryPerson] {
        guard !search.isEmpty else { return directMessages.matches }
        return directMessages.matches.filter {
            $0.displayName.localizedCaseInsensitiveContains(search)
                || $0.username.localizedCaseInsensitiveContains(search)
        }
    }

    private var matchedIDs: Set<String> {
        Set(directMessages.matches.map(\.phoneHash))
    }

    private var invitable: [AddressBookEntry] {
        let onApp = matchedIDs
        let pool = contacts.entries.filter { entry in
            !entry.hashes.contains(where: { onApp.contains($0) })
        }
        guard !search.isEmpty else { return Array(pool.prefix(100)) }
        return pool.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                if !contacts.isAuthorized && !contacts.hasSkippedPermission && !contacts.isDenied {
                    permissionPrompt
                } else {
                    list
                }
            }
            .navigationTitle("New Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            if contacts.isAuthorized {
                if contacts.entries.isEmpty { await contacts.load() }
                await directMessages.syncContacts(with: contacts)
            }
        }
    }

    // MARK: - Permission

    private var permissionPrompt: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Theme.accentSoft)
                    .frame(width: 92, height: 92)
                Image(systemName: "person.2.badge.key.fill")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(Theme.accent)
            }

            VStack(spacing: 10) {
                Text("Find friends already here")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Rocket Chat checks your contacts against the app so you can message people you already know. Numbers are scrambled on your phone first — we never see them, and contacts who aren't on Rocket Chat are never uploaded.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 10) {
                Button {
                    Task {
                        await contacts.requestAccess()
                        if contacts.isAuthorized {
                            await directMessages.syncContacts(with: contacts)
                        }
                    }
                } label: {
                    Text("Allow Contacts")
                        .font(.headline)
                        .foregroundStyle(Theme.background)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }

                Button("Skip — search by number") {
                    contacts.hasSkippedPermission = true
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
            }
        }
        .padding(28)
    }

    // MARK: - List

    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                searchField

                if isNumberQuery {
                    numberSection
                }

                if !onAppMatches.isEmpty {
                    SectionHeader(title: "On Rocket Chat", count: onAppMatches.count)
                    ForEach(onAppMatches) { person in
                        PersonRow(person: person, isBusy: isOpening) {
                            open(person)
                        }
                    }
                }

                if contacts.isAuthorized && !invitable.isEmpty {
                    SectionHeader(title: "Invite to Rocket Chat", count: invitable.count)
                    ForEach(invitable) { entry in
                        InviteRow(entry: entry)
                    }
                }

                if contacts.isDenied {
                    deniedNotice
                }

                if onAppMatches.isEmpty && invitable.isEmpty && !isNumberQuery {
                    emptyNotice
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
            TextField("Name or phone number", text: $search)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.textPrimary)
                .submitLabel(.search)
                .onSubmit { if isNumberQuery { lookUpNumber() } }
                .onChange(of: search) { _, _ in
                    numberResult = nil
                    numberMiss = false
                }
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var numberSection: some View {
        SectionHeader(title: "Phone number", count: nil)

        if let person = numberResult {
            PersonRow(person: person, isBusy: isOpening) { open(person) }
        } else if numberMiss {
            InfoCard(
                icon: "person.fill.questionmark",
                title: "Not on Rocket Chat yet",
                message: "Nobody with that number has an account. Invite them and try again later."
            )
        } else {
            Button(action: lookUpNumber) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Theme.accentSoft)
                            .frame(width: 44, height: 44)
                        if isSearchingNumber {
                            ProgressView().tint(Theme.accent)
                        } else {
                            Image(systemName: "phone.arrow.up.right.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Look up \(search)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Search everyone on Rocket Chat by number")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isSearchingNumber)
        }
    }

    private var deniedNotice: some View {
        InfoCard(
            icon: "lock.fill",
            title: "Contacts are turned off",
            message: "Turn on Contacts for Rocket Chat in the Settings app to see which friends are already here. You can still search by number."
        )
    }

    private var emptyNotice: some View {
        InfoCard(
            icon: "magnifyingglass",
            title: search.isEmpty ? "Nobody here yet" : "No matches",
            message: search.isEmpty
                ? "None of your contacts are on Rocket Chat yet. Search a phone number to find someone."
                : "Try a different name, or type a full phone number."
        )
    }

    // MARK: - Actions

    private func lookUpNumber() {
        guard !isSearchingNumber else { return }
        isSearchingNumber = true
        numberMiss = false

        Task {
            defer { isSearchingNumber = false }
            let found = await directMessages.findPerson(phone: search)
            numberResult = found
            numberMiss = found == nil
        }
    }

    private func open(_ person: DirectoryPerson) {
        guard let userID = auth.userID, !isOpening else { return }
        isOpening = true

        Task {
            defer { isOpening = false }
            let conversation = await directMessages.openChat(
                with: person,
                myUserID: userID,
                myUsername: auth.profile?.username ?? "You",
                context: modelContext
            )
            guard let conversation else { return }
            onOpen(conversation)
        }
    }
}

// MARK: - Rows

private struct PersonRow: View {
    let person: DirectoryPerson
    let isBusy: Bool
    var onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                ContactAvatar(imageData: person.imageData, name: person.displayName, tint: Theme.cyan)

                VStack(alignment: .leading, spacing: 2) {
                    Text(person.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text(person.isSaved ? person.username : "On Rocket Chat")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Text("Chat")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.background)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.accentGradient, in: Capsule())
            }
            .padding(12)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(isBusy ? 0.6 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
    }
}

private struct InviteRow: View {
    let entry: AddressBookEntry
    @State private var isSharing = false

    var body: some View {
        HStack(spacing: 12) {
            ContactAvatar(imageData: entry.imageData, name: entry.name, tint: Theme.textTertiary)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(PhoneNumber.pretty(entry.rawNumber))
                    .font(.caption)
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                isSharing = true
            } label: {
                Text("Invite")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.accentSoft, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(Theme.surface.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .sheet(isPresented: $isSharing) {
            ShareSheet(items: ["Join me on Rocket Chat — anonymous chats from the street, and messages with people you know."])
        }
    }
}

struct ContactAvatar: View {
    let imageData: Data?
    let name: String
    var tint: Color = Theme.cyan
    var size: CGFloat = 44

    private var initials: String {
        let letters = name
            .split(separator: " ")
            .compactMap { $0.first.map(String.init) }
            .prefix(2)
            .joined()
            .uppercased()
        return letters.isEmpty ? "?" : letters
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(tint.opacity(0.18))
            if let imageData, let image = UIImage(data: imageData) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .allowsHitTesting(false)
            } else {
                Text(initials)
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

private struct SectionHeader: View {
    let title: String
    let count: Int?

    var body: some View {
        HStack(spacing: 6) {
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.textTertiary)
                .tracking(0.8)
            if let count {
                Text("\(count)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            Spacer()
        }
        .padding(.top, 8)
    }
}

private struct InfoCard: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(Theme.accent)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(message)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Minimal share sheet bridge for contact invites.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
