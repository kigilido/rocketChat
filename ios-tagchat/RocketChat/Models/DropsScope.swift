//
//  DropsScope.swift
//  RocketChat
//

import SwiftUI

/// Which half of the Drops tab is on screen.
///
/// `street` is the ephemeral map of questions, alerts, notes and events.
/// `lostFound` is the board of lost and found items, which outlives the street
/// side because those posts stay up until they're resolved.
enum DropsScope: String, CaseIterable, Identifiable, Codable {
    case street
    case lostFound

    var id: String { rawValue }

    var title: String {
        switch self {
        case .street: return "Street"
        case .lostFound: return "Lost & Found"
        }
    }

    var systemImage: String {
        switch self {
        case .street: return "mappin.and.ellipse"
        case .lostFound: return "shippingbox.fill"
        }
    }
}
