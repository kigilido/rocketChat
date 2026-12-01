//
//  PlateTile.swift
//  RocketChat
//

import SwiftUI

/// The scanned plate, shown in full as evenly spaced monospaced characters.
///
/// Full rather than masked: this is the one screen where the viewer is already
/// looking at the physical plate with their own eyes, so hiding it protects
/// nobody while making a correct read look like a failed one. Masking still
/// applies everywhere another person can see — chat lists, map pins, titles.
struct PlateTile: View {
    let plate: String
    /// Tapping starts a correction. `nil` renders a read-only tile.
    var onEdit: (() -> Void)?

    @State private var hasLanded: Bool = false

    private var characters: [(offset: Int, element: Character)] {
        Array(plate.enumerated())
    }

    var body: some View {
        Group {
            if let onEdit {
                Button(action: onEdit) { tile }
                    .buttonStyle(.plain)
            } else {
                tile
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.7)) {
                hasLanded = true
            }
        }
    }

    private var tile: some View {
        VStack(spacing: 8) {
            HStack(spacing: 5) {
                ForEach(characters, id: \.offset) { item in
                    Text(String(item.element))
                        .font(.system(size: 27, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 26)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(Theme.background.opacity(0.55))
                        )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.55), lineWidth: 1.5)
            )
            // Brief glow as the tile settles, so a lock-in reads as confirmed.
            .shadow(color: Theme.accent.opacity(hasLanded ? 0.18 : 0.5), radius: hasLanded ? 8 : 20)
            .scaleEffect(hasLanded ? 1 : 0.94)

            if onEdit != nil {
                Label("Tap to fix a character", systemImage: "pencil")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Plate \(characters.map { String($0.element) }.joined(separator: " "))")
        .accessibilityHint(onEdit == nil ? "" : "Tap to correct a character")
    }
}
