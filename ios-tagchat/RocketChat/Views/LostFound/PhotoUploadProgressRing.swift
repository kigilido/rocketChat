//
//  PhotoUploadProgressRing.swift
//  RocketChat
//

import SwiftUI

/// Upload status shown over the photo being posted: a determinate ring while
/// bytes are moving, plus the stage in words.
///
/// Sits on the photo rather than next to the button because that's where the
/// user's mental model of "my picture is going up" lives.
struct PhotoUploadProgressRing: View {
    let phase: PhotoUploadPhase
    let tint: Color

    /// Sweeps continuously once the bytes are gone and the wait is on the
    /// server, where there's no fraction left to report.
    @State private var isSweeping: Bool = false

    private var isIndeterminate: Bool {
        phase == .finishing || phase == .publishing
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Theme.textPrimary.opacity(0.15), lineWidth: 5)

                Circle()
                    // A hair of trim at 0 so the ring never looks broken.
                    .trim(from: 0, to: max(phase.fraction, 0.02))
                    .stroke(tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.3), value: phase.fraction)

                if isIndeterminate {
                    Circle()
                        .trim(from: 0, to: 0.18)
                        .stroke(
                            tint.opacity(0.9),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(isSweeping ? 300 : -60))
                        .animation(
                            .linear(duration: 0.9).repeatForever(autoreverses: false),
                            value: isSweeping
                        )
                }

                Text(phase.percentText)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(Theme.textPrimary)
            }
            .frame(width: 66, height: 66)

            Text(phase.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .transition(.opacity)
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onAppear { isSweeping = true }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(phase.label)
        .accessibilityValue(phase.percentText)
    }
}

/// Slim determinate track used when there's no photo to overlay — publishing a
/// text-only post still deserves visible movement.
struct PublishProgressBar: View {
    let phase: PhotoUploadPhase
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(phase.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.textPrimary.opacity(0.12))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(proxy.size.width * phase.fraction, 4))
                }
            }
            .frame(height: 4)
            .animation(.easeOut(duration: 0.3), value: phase.fraction)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(phase.label)
        .accessibilityValue(phase.percentText)
    }
}
