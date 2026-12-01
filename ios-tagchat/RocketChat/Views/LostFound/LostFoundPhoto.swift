//
//  LostFoundPhoto.swift
//  RocketChat
//

import SwiftUI

/// An item's photo, fetched through a short-lived signed URL because the bucket
/// is private.
///
/// Uses the Color-as-anchor pattern: a `.fill` image would otherwise widen the
/// layout frame and break the card grid, and `.allowsHitTesting(false)` keeps
/// taps flowing to the card button underneath.
struct LostFoundPhoto: View {
    let item: LostFoundItem
    var height: CGFloat = 150
    var cornerRadius: CGFloat = 14

    @Environment(LostFoundService.self) private var lostFound

    @State private var url: URL?
    @State private var didResolve: Bool = false

    var body: some View {
        Color(Theme.surfaceElevated)
            .frame(height: height)
            .overlay {
                if let url {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure:
                            placeholder(systemImage: "photo.badge.exclamationmark")
                        case .empty:
                            ProgressView()
                                .tint(Theme.textTertiary)
                        @unknown default:
                            placeholder(systemImage: "photo")
                        }
                    }
                } else if didResolve {
                    placeholder(systemImage: "photo.badge.exclamationmark")
                } else {
                    ProgressView()
                        .tint(Theme.textTertiary)
                }
            }
            .allowsHitTesting(false)
            .clipShape(.rect(cornerRadius: cornerRadius))
            .task(id: item.photoPath) {
                didResolve = false
                url = await lostFound.photoURL(for: item)
                didResolve = true
            }
    }

    private func placeholder(systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(.system(size: 22, weight: .light))
            .foregroundStyle(Theme.textTertiary)
    }
}

/// The lost / found badge used on cards, pins and detail headers.
struct LostFoundBadge: View {
    let kind: LostFoundKind
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: kind.systemImage)
                .font(.system(size: compact ? 9 : 11, weight: .bold))
            Text(kind.title.uppercased())
                .font(.system(size: compact ? 9 : 10, weight: .heavy))
                .tracking(0.6)
        }
        .foregroundStyle(Theme.background)
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, compact ? 3 : 4)
        .background(kind.tint, in: Capsule())
    }
}

/// Quiet status marker. Open items get nothing — only the states that need
/// explaining show up, so the board doesn't shout.
struct LostFoundStatusChip: View {
    let status: LostFoundStatus

    /// Awaiting-confirmation gently pulses; everything else sits still.
    @State private var pulse: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: status.systemImage)
                .font(.system(size: 9, weight: .bold))
            Text(status == .pendingReturn ? "Confirming" : status.title)
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(status.tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(Theme.background.opacity(0.72))
                .overlay(
                    Capsule().strokeBorder(status.tint.opacity(pulse ? 0.9 : 0.35), lineWidth: 1)
                )
        )
        .onAppear {
            guard status == .pendingReturn else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
