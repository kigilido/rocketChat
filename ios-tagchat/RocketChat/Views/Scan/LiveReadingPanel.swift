//
//  LiveReadingPanel.swift
//  RocketChat
//

import SwiftUI

/// Shows what the camera is reading right now, and locks it in on tap.
///
/// Holds its shape while empty so the layout never jumps as readings come and
/// go, and animates between values so a sharpening transcript settles rather
/// than flickering between guesses.
struct LiveReadingPanel: View {
    let reading: ScanCandidate?
    let onLock: (ScanCandidate) -> Void

    private var isPlate: Bool { reading?.kind == .licensePlate }

    var body: some View {
        Button {
            guard let reading else { return }
            onLock(reading)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: reading == nil ? "viewfinder" : "lock.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(reading == nil ? Theme.textTertiary : Theme.accent)
                    .contentTransition(.symbolEffect(.replace))

                if let reading {
                    Text(reading.display)
                        .font(.system(
                            size: 19,
                            weight: .bold,
                            design: isPlate ? .monospaced : .default
                        ))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .contentTransition(.numericText())

                    Text("Tap to lock")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.accentSoft, in: Capsule())
                } else {
                    Text("Searching for a plate…")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minWidth: 240)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(
                        reading == nil ? Color.white.opacity(0.12) : Theme.accent.opacity(0.7),
                        lineWidth: 1.5
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(reading == nil)
        .animation(.easeInOut(duration: 0.22), value: reading?.display)
        .sensoryFeedback(.selection, trigger: reading?.display)
        .accessibilityLabel(
            reading.map { "Reading \($0.display). Tap to lock in." }
                ?? "Searching for a plate"
        )
    }
}
