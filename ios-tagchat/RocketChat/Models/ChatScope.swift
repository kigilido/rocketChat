//
//  ChatScope.swift
//  RocketChat
//

import SwiftUI

/// Which half of the Chats tab a conversation belongs to.
///
/// `general` is everything anonymous the app generates from the real world —
/// scanned plates, QR codes, signs, and map drops. `contact` is a named 1:1
/// thread with someone from the address book or a phone-number lookup.
enum ChatScope: String, CaseIterable, Identifiable, Codable {
    case general
    case contact

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return "General"
        case .contact: return "Contacts"
        }
    }

    var systemImage: String {
        switch self {
        case .general: return "dot.radiowaves.left.and.right"
        case .contact: return "person.2.fill"
        }
    }
}
