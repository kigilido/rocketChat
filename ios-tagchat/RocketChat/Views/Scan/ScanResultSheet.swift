//
//  ScanResultSheet.swift
//  RocketChat
//

import SwiftUI
import SwiftData

/// Confirmation sheet shown after the user locks in a scan.
///
/// Shows the plate in full — and lets it be corrected — because the value here
/// decides the room key, so a misread character silently splits two people into
/// separate rooms. Masking still applies everywhere else.
struct ScanResultSheet: View {
    @Bindable var viewModel: ScanViewModel
    var onStart: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var ttl: ConversationTTL = .day
    @State private var scanCount: Int = 1
    @State private var isEditing: Bool = false
    @State private var draft: String = ""
    @State private var correctionCount: Int = 0
    @FocusState private var isFieldFocused: Bool

    private var detectedValue: String { viewModel.detectedValue ?? "" }
    private var isPlate: Bool { viewModel.detectedKind == .licensePlate }

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(viewModel.detectedKind.tint.opacity(0.18))
                    .frame(width: 72, height: 72)
                Image(systemName: viewModel.detectedKind.systemImage)
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(viewModel.detectedKind.tint)
            }
            .padding(.top, 4)

            VStack(spacing: 8) {
                if isPlate {
                    plateSection
                } else {
                    Text(detectedValue.isEmpty ? "Unknown" : detectedValue)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .truncationMode(.middle)
                }

                Text("\(viewModel.detectedKind.title) detected")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            // Tag activity feed indicator
            TagActivityBadge(scanCount: scanCount, kind: viewModel.detectedKind)

            // Ephemeral TTL picker
            VStack(spacing: 8) {
                Label("Chat lifespan", systemImage: "timer")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                Picker("Lifespan", selection: $ttl) {
                    ForEach(ConversationTTL.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }

            Label("Your identity stays anonymous", systemImage: "eye.slash.fill")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.cyan)

            Button(action: {
                onStart()
                dismiss()
            }) {
                Text("Start Anonymous Chat")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Theme.accentGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            Button("Cancel") {
                viewModel.reset()
                dismiss()
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.textSecondary)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Theme.surface)
        .onAppear { checkExistingScans() }
        // The room key is derived from the value, so a correction changes which
        // room this opens — the activity count has to follow it.
        .onChange(of: viewModel.detectedValue) { _, _ in checkExistingScans() }
        .sensoryFeedback(.success, trigger: correctionCount)
    }

    // MARK: - Plate

    @ViewBuilder
    private var plateSection: some View {
        if isEditing {
            VStack(spacing: 10) {
                TextField("Plate", text: $draft)
                    .font(.system(size: 26, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .keyboardType(.asciiCapable)
                    .focused($isFieldFocused)
                    .submitLabel(.done)
                    .onSubmit { commitCorrection() }
                    // Plates are letters and digits only, and short — filter as
                    // typed so the field can't hold something unmatchable.
                    .onChange(of: draft) { _, newValue in
                        let cleaned = PlateReading.normalizedPlate(newValue)
                        if cleaned != newValue { draft = cleaned }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Theme.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Theme.accent, lineWidth: 1.5)
                    )

                HStack(spacing: 14) {
                    Button("Cancel") { isEditing = false }
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)

                    Button("Save plate") { commitCorrection() }
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.accent)
                        .disabled(draft.isEmpty)
                }
            }
        } else {
            VStack(spacing: 8) {
                PlateTile(plate: detectedValue) { beginEditing() }

                Text("This plate is what puts you both in the same room — fix it if a character is wrong.")
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
        }
    }

    private func beginEditing() {
        draft = detectedValue
        isEditing = true
        isFieldFocused = true
    }

    private func commitCorrection() {
        guard !draft.isEmpty else { return }
        viewModel.applyCorrection(draft)
        correctionCount += 1
        isEditing = false
        isFieldFocused = false
    }

    private func checkExistingScans() {
        guard let value = viewModel.detectedValue else { return }
        let roomKey = TagPrivacy.roomKey(for: value, kind: viewModel.detectedKind)
        let descriptor = FetchDescriptor<ScannedTag>(
            predicate: #Predicate { $0.roomKey == roomKey }
        )
        if let existing = try? modelContext.fetch(descriptor).first {
            scanCount = existing.scanCount + 1
        }
    }
}

/// Shows how many times this tag has been scanned — the activity feed.
private struct TagActivityBadge: View {
    let scanCount: Int
    let kind: TagKind

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "antenna.radiowaves.left.and.right")
                .font(.caption)
            if scanCount > 1 {
                Text("\(scanCount) scans — tag is active")
                    .font(.caption.weight(.medium))
            } else {
                Text("First scan of this tag")
                    .font(.caption.weight(.medium))
            }
        }
        .foregroundStyle(scanCount > 1 ? Theme.accent : Theme.textSecondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            (scanCount > 1 ? Theme.accentSoft : Theme.surfaceElevated),
            in: Capsule()
        )
    }
}
