//
//  DeepLink.swift
//  RocketChat
//
//  Parsing and building the `rocketchat://` links the app shares and opens.
//

import Foundation
import CoreLocation

/// A place inside the app that an external link can point at.
///
/// Links are deliberately thin. An item link carries only its id, never its
/// coordinates: the location comes back from the server after opening, so a
/// forwarded link can't be mined for where something was found by anyone who
/// isn't already signed in and able to see the board.
nonisolated enum DeepLink: Hashable, Sendable {
    case lostFoundItem(UUID)
    case mapSpot(latitude: Double, longitude: Double, distance: Double)

    /// The scheme every link uses, both when built and when parsed.
    static let scheme = "rocketchat"

    // MARK: - Parsing

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }

        let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems ?? []

        func value(_ name: String) -> String? {
            query.first { $0.name == name }?.value
        }

        switch url.host()?.lowercased() {
        case "item":
            guard let raw = value("id"), let id = UUID(uuidString: raw) else { return nil }
            self = .lostFoundItem(id)

        case "map":
            guard
                let lat = value("lat").flatMap(Double.init),
                let lng = value("lng").flatMap(Double.init),
                CLLocationCoordinate2DIsValid(
                    CLLocationCoordinate2D(latitude: lat, longitude: lng)
                )
            else { return nil }

            // Zoom is optional — a link without it still opens somewhere sane.
            let distance = value("z").flatMap(Double.init) ?? 1_200
            self = .mapSpot(latitude: lat, longitude: lng, distance: distance)

        default:
            return nil
        }
    }

    // MARK: - Building

    var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme

        switch self {
        case .lostFoundItem(let id):
            components.host = "item"
            components.queryItems = [
                URLQueryItem(name: "id", value: id.uuidString.lowercased())
            ]

        case .mapSpot(let latitude, let longitude, let distance):
            components.host = "map"
            components.queryItems = [
                URLQueryItem(name: "lat", value: String(format: "%.6f", latitude)),
                URLQueryItem(name: "lng", value: String(format: "%.6f", longitude)),
                URLQueryItem(name: "z", value: String(format: "%.0f", distance)),
            ]
        }

        // Components are assembled from validated values, so the only way this
        // fails is a programming error — fall back rather than trapping.
        return components.url ?? URL(string: "\(Self.scheme)://")!
    }
}
