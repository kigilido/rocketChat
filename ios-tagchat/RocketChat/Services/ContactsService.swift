//
//  ContactsService.swift
//  RocketChat
//
//  Reads the address book locally and turns it into hashed lookup keys. Raw
//  phone numbers and names never leave the device.
//

import Foundation
import Contacts

/// One person from the device address book.
struct AddressBookEntry: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    /// The number as the user typed it, for display and invites.
    let rawNumber: String
    /// Every E.164 reading of `rawNumber` we consider plausible.
    let candidates: [String]
    let imageData: Data?

    var hashes: [String] { candidates.map(PhoneNumber.hash) }
}

@Observable
@MainActor
final class ContactsService {
    /// Whether the user has been asked, and what they said.
    private(set) var authorizationStatus: CNAuthorizationStatus
    private(set) var entries: [AddressBookEntry] = []
    private(set) var isLoading: Bool = false
    /// Set when the user explicitly skipped the permission prompt, so the
    /// Contacts tab stops nagging and falls back to number search.
    var hasSkippedPermission: Bool {
        didSet { UserDefaults.standard.set(hasSkippedPermission, forKey: skipKey) }
    }

    private let skipKey = "tagchat.contacts.skippedPermission"
    private let store = CNContactStore()

    init() {
        authorizationStatus = CNContactStore.authorizationStatus(for: .contacts)
        hasSkippedPermission = UserDefaults.standard.bool(forKey: skipKey)
    }

    var isAuthorized: Bool {
        // `.limited` (iOS 18+) still returns whatever the user chose to share.
        if #available(iOS 18.0, *), authorizationStatus == .limited { return true }
        return authorizationStatus == .authorized
    }

    var isDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    /// Ask for address-book access, then load if it was granted.
    func requestAccess() async {
        do {
            let granted = try await store.requestAccess(for: .contacts)
            authorizationStatus = CNContactStore.authorizationStatus(for: .contacts)
            if granted {
                hasSkippedPermission = false
                await load()
            }
        } catch {
            print("ContactsService.requestAccess failed: \(error)")
            authorizationStatus = CNContactStore.authorizationStatus(for: .contacts)
        }
    }

    /// Forget the cached address book. The system permission itself can only be
    /// revoked in Settings, so we also stop reading it until re-synced.
    func disconnect() {
        entries = []
        hasSkippedPermission = true
    }

    /// Read every contact that has at least one usable phone number.
    func load() async {
        guard isAuthorized else { return }
        isLoading = true
        defer { isLoading = false }

        let store = self.store
        let loaded: [AddressBookEntry] = await Task.detached(priority: .userInitiated) {
            let keys: [CNKeyDescriptor] = [
                CNContactGivenNameKey as CNKeyDescriptor,
                CNContactFamilyNameKey as CNKeyDescriptor,
                CNContactOrganizationNameKey as CNKeyDescriptor,
                CNContactPhoneNumbersKey as CNKeyDescriptor,
                CNContactThumbnailImageDataKey as CNKeyDescriptor,
            ]
            let request = CNContactFetchRequest(keysToFetch: keys)
            request.sortOrder = .givenName

            var results: [AddressBookEntry] = []
            var seenCandidates = Set<String>()

            do {
                try store.enumerateContacts(with: request) { contact, _ in
                    let name = [contact.givenName, contact.familyName]
                        .filter { !$0.isEmpty }
                        .joined(separator: " ")
                    let display = name.isEmpty ? contact.organizationName : name
                    guard !display.isEmpty else { return }

                    for number in contact.phoneNumbers {
                        let raw = number.value.stringValue
                        let candidates = PhoneNumber.candidates(for: raw)
                        guard !candidates.isEmpty else { continue }

                        // The same number often appears on several cards (work,
                        // mobile, duplicates) — keep the first reading only.
                        guard let key = candidates.first, !seenCandidates.contains(key) else { continue }
                        seenCandidates.insert(key)

                        results.append(AddressBookEntry(
                            id: "\(contact.identifier):\(number.identifier)",
                            name: display,
                            rawNumber: raw,
                            candidates: candidates,
                            imageData: contact.thumbnailImageData
                        ))
                    }
                }
            } catch {
                print("ContactsService enumerate failed: \(error)")
            }

            return results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value

        entries = loaded
    }

    /// Every hash we can ask the directory about, de-duplicated.
    var allHashes: [String] {
        Array(Set(entries.flatMap(\.hashes)))
    }

    /// The address-book entry a directory hash came from, for naming a thread.
    func entry(forHash hash: String) -> AddressBookEntry? {
        entries.first { $0.hashes.contains(hash) }
    }
}
