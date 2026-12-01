//
//  LostFoundCard.swift
//  RocketChat
//

import SwiftUI

/// A board row. Leads with the photo when there is one and falls back to a
/// typographic layout when there isn't, so a mixed board still looks deliberate.
struct LostFoundCard: View {
    let item: LostFoundItem
    let distance: String?
    var now: Date = .now
    let onTap: () -> Void

    private var kind: LostFoundKind { item.itemKind }
    private var status: LostFoundStatus { item.itemStatus }

    /// Reunited and closed posts step back visually rather than disappearing.
    private var isMuted: Bool { status.isResolved }

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                if item.photoPath != nil {
                    LostFoundPhoto(item: item, height: 168, cornerRadius: 14)
                        .overlay(alignment: .topLeading) {
                            LostFoundBadge(kind: kind)
                                .padding(10)
                        }
                        .overlay(alignment: .topTrailing) {
                            if status != .open {
                                LostFoundStatusChip(status: status)
                                    .padding(10)
                            }
                        }
                        .padding(.bottom, 12)
                } else {
                    HStack(spacing: 8) {
                        LostFoundBadge(kind: kind)
                        if status != .open {
                            LostFoundStatusChip(status: status)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: kind == .lost ? "questionmark.circle" : "sparkle.magnifyingglass")
                            .font(.system(size: 20, weight: .light))
                            .foregroundStyle(kind.tint.opacity(0.35))
                    }
                    .padding(.bottom, 10)
                }

                Text(item.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if let body = item.body, !body.isEmpty {
                    Text(body)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .padding(.top, 4)
                }

                footer
                    .padding(.top, 10)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(kind.tint.opacity(isMuted ? 0.12 : 0.28), lineWidth: 1)
            )
            .opacity(isMuted ? 0.62 : 1)
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if let distance {
                Label(distance, systemImage: "location.fill")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }

            if let age = RelativeAge.compact(from: item.createdAt, now: now) {
                Label(age, systemImage: "clock")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer(minLength: 0)

            if item.replyCount > 0 {
                Label("\(item.replyCount)", systemImage: "bubble.left.fill")
                    .font(.caption2)
                    .foregroundStyle(kind.tint)
            }
        }
    }
}
