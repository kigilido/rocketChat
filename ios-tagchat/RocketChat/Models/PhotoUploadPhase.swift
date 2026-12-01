//
//  PhotoUploadPhase.swift
//  RocketChat
//
//  Where a lost & found post is in the publish pipeline.
//

import Foundation

/// Stage of publishing a lost & found item, so the composer can report real
/// status instead of an opaque spinner.
///
/// Posting an item is three distinct pieces of work — stripping the photo's
/// metadata, pushing the bytes, then writing the row — and on a weak connection
/// the middle one dominates. Modelling them separately means a stalled upload
/// looks stalled rather than looking like a frozen app.
nonisolated enum PhotoUploadPhase: Equatable {
    case idle
    /// Re-encoding the picked photo to drop EXIF/GPS.
    case preparing
    /// Bytes on the wire, carrying the fraction actually sent.
    case uploading(Double)
    /// Body sent; waiting for storage to acknowledge it.
    case finishing
    /// Writing the item row.
    case publishing
    case done

    var isActive: Bool {
        switch self {
        case .idle, .done: return false
        case .preparing, .uploading, .finishing, .publishing: return true
        }
    }

    /// Progress across the whole publish, not just the byte transfer — the bar
    /// shouldn't hit 100% while the row is still being written.
    var fraction: Double {
        switch self {
        case .idle: return 0
        case .preparing: return 0.06
        case .uploading(let sent): return 0.06 + min(max(sent, 0), 1) * 0.74
        case .finishing: return 0.86
        case .publishing: return 0.94
        case .done: return 1
        }
    }

    var label: String {
        switch self {
        case .idle: return ""
        case .preparing: return "Stripping photo location data…"
        case .uploading: return "Uploading photo…"
        case .finishing: return "Almost there…"
        case .publishing: return "Publishing your post…"
        case .done: return "Posted"
        }
    }

    /// Percentage shown inside the ring. Indeterminate stages still read as
    /// forward motion rather than blanking out.
    var percentText: String {
        "\(Int((fraction * 100).rounded()))%"
    }

    /// Title for the primary action button while a publish is in flight.
    var actionLabel: String? {
        switch self {
        case .idle, .done: return nil
        case .preparing: return "Preparing…"
        case .uploading: return "Uploading…"
        case .finishing: return "Almost there…"
        case .publishing: return "Publishing…"
        }
    }
}
