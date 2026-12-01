//
//  DropsScopeToggle.swift
//  RocketChat
//

import SwiftUI

/// The two-sided switch at the top of the Drops tab. Street sits on the left,
/// Lost & Found on the right — the same sliding pill as the Chats tab so the
/// gesture is already familiar.
struct DropsScopeToggle: View {
    @Binding var scope: DropsScope
    let streetCount: Int
    let lostFoundCount: Int

    @Namespace private var highlight

    var body: some View {
        HStack(spacing: 0) {
            segment(.street, count: streetCount)
            segment(.lostFound, count: lostFoundCount)
        }
        .padding(4)
        .background(
            Capsule(style: .continuous)
                .fill(Theme.surface)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
        .shadow(color: Theme.accent.opacity(0.18), radius: 14, y: 6)
    }

    private func segment(_ option: DropsScope, count: Int) -> some View {
        let isSelected = scope == option

        return Button {
            guard !isSelected else { return }
            #if canImport(UIKit)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            #endif
            withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                scope = option
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: option.systemImage)
                    .font(.system(size: 12, weight: .bold))
                Text(option.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if count > 0 {
                    Text(count > 99 ? "99+" : "\(count)")
                        .font(.system(size: 11, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? Theme.background : Theme.accent)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill(
                                isSelected
                                    ? Theme.background.opacity(0.28)
                                    : Theme.accent.opacity(0.18)
                            )
                        )
                }
            }
            .foregroundStyle(isSelected ? Theme.background : Theme.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    Capsule(style: .continuous)
                        .fill(Theme.accentGradient)
                        .matchedGeometryEffect(id: "dropsScopeHighlight", in: highlight)
                }
            }
            .contentShape(Capsule())
        } 
        .buttonStyle(.plain)
        .accessibilityLabel("\(option.title) drops")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
