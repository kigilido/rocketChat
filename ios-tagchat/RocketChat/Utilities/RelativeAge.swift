//
//  RelativeAge.swift
//  RocketChat
//

import Foundation

/// Compact "how long ago" labels that fit on map pins and card footers.
nonisolated enum RelativeAge {
    /// "now", "12m", "3h", "2d", "3w", "2mo". Nil when there's no timestamp.
    /// Future dates clamp to "now" so clock skew never renders as "in 4 hours".
    static func compact(from date: Date?, now: Date = .now) -> String? {
        guard let date else { return nil }

        let seconds = now.timeIntervalSince(date)
        guard seconds > 60 else { return "now" }

        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(minutes)m" }

        let hours = minutes / 60
        if hours < 24 { return "\(hours)h" }

        let days = hours / 24
        if days < 7 { return "\(days)d" }

        let weeks = days / 7
        if days < 30 { return "\(weeks)w" }

        return "\(days / 30)mo"
    }

    /// Longer phrasing for detail screens, e.g. "Posted 3 days ago".
    static func spelled(from date: Date?) -> String? {
        guard let date else { return nil }
        if date > .now { return "just now" }
        return date.formatted(.relative(presentation: .named))
    }
}
