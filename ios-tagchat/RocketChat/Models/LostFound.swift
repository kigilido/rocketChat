//
//  LostFound.swift
//  RocketChat
//

import SwiftUI

/// Which direction a lost & found post points: someone is missing a thing, or
/// someone picked one up. Raw values match the `kind` column.
nonisolated enum LostFoundKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case lost
    case found

    var id: String { rawValue }

    /// Short label used on badges and filter chips.
    var title: String {
        switch self {
        case .lost: return "Lost"
        case .found: return "Found"
        }
    }

    /// First-person phrasing for the composer's intent picker.
    var intentTitle: String {
        switch self {
        case .lost: return "I lost this"
        case .found: return "I found this"
        }
    }

    var systemImage: String {
        switch self {
        case .lost: return "magnifyingglass"
        case .found: return "hand.raised.fill"
        }
    }

    var titlePrompt: String {
        switch self {
        case .lost: return "Black leather wallet"
        case .found: return "Set of keys with a red fob"
        }
    }

    var bodyPrompt: String {
        switch self {
        case .lost: return "Where you last had it, any markings that identify it"
        case .found: return "Where it turned up and where it is now"
        }
    }

    /// Copy for the composer's location row.
    var locationHint: String {
        switch self {
        case .lost: return "Pinned where you think you lost it."
        case .found: return "Pinned where you picked it up."
        }
    }

    /// What the primary action on someone else's post does.
    var contactTitle: String {
        switch self {
        case .lost: return "I think I found this"
        case .found: return "I think this is mine"
        }
    }

    /// Warm amber for lost, cool mint for found — a matched pair that still
    /// reads apart from the street drop palette.
    @MainActor var tint: Color {
        switch self {
        case .lost: return Color(hex: 0xFFAE2B)
        case .found: return Color(hex: 0x35F0B0)
        }
    }
}

/// Where a lost & found post sits in its lifecycle.
///
/// Nothing expires on a timer here, so the only way out is a two-sided return
/// handshake (`pendingReturn` → `reunited`) or the author closing the post.
nonisolated enum LostFoundStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case open
    case pendingReturn = "pending_return"
    case reunited
    case closed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .open: return "Open"
        case .pendingReturn: return "Awaiting confirmation"
        case .reunited: return "Reunited"
        case .closed: return "Closed"
        }
    }

    var systemImage: String {
        switch self {
        case .open: return "circle.dashed"
        case .pendingReturn: return "hourglass"
        case .reunited: return "checkmark.seal.fill"
        case .closed: return "archivebox.fill"
        }
    }

    /// Resolved posts drop out of the default board view.
    var isResolved: Bool {
        self == .reunited || self == .closed
    }

    @MainActor var tint: Color {
        switch self {
        case .open: return Theme.textSecondary
        case .pendingReturn: return Theme.cyan
        case .reunited: return Theme.accent
        case .closed: return Theme.textTertiary
        }
    }
}

/// The board's lost/found narrowing. Distinct from `LostFoundKind` because it
/// carries an "everything" case.
nonisolated enum LostFoundFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case lost
    case found

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All"
        case .lost: return "Lost"
        case .found: return "Found"
        }
    }

    var kind: LostFoundKind? {
        switch self {
        case .all: return nil
        case .lost: return .lost
        case .found: return .found
        }
    }
}
