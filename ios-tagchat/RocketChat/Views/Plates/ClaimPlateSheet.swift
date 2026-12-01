//
//  ClaimPlateSheet.swift
//  RocketChat
//
//  Claiming a plate as its owner. A claim opens a challenge window — if nobody
//  else claims the same plate before it closes, the claimant becomes the
//  verified owner and the plate's room switches to owner-approved membership.
//

import SwiftUI
import PhotosUI
import Combine

struct ClaimPlateSheet: View {
    let roomKey: String
    let plateLabel: String

    @Environment(\.dismiss) private var dismiss
    @Environment(AuthService.self) private var auth
    @Environment(LocationService.self) private var location
    @Environment(PlateOwnershipService.self) private var plates

    @State private var pickerItem: PhotosPickerItem?
    @State private var evidence: Data?
    @State private var isLoadingImage: Bool = false
    @State private var now: Date = .now

    private var claim: PlateClaim? { plates.claim(for: roomKey) }

    private var isMyClaim: Bool {
        guard let claim, let me = auth.userID else { return false }
        return claim.claimantId == me
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        header

                        if let claim, claim.state == .verified || isMyClaim {
                            ClaimStatusCard(claim: claim, isMine: isMyClaim, now: now)
                            if isMyClaim, claim.state != .verified {
                                withdrawButton(claim)
                            }
                        } else {
                            claimForm
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Plate ownership")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task { await plates.refresh(roomKey: roomKey) }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { now = $0 }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            loadEvidence(from: item)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.accentSoft)
                    .frame(width: 74, height: 74)
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 32, weight: .semibold))
                    .foregroundStyle(Theme.accentGradient)
            }

            Text(plateLabel)
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("Claiming your plate makes you its owner. You decide who's allowed into this plate's conversation.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 8)
    }

    // MARK: - Claim form

    private var claimForm: some View {
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel("Proof of ownership")

                PhotosPicker(selection: $pickerItem, matching: .images) {
                    EvidenceWell(data: evidence, isLoading: isLoadingImage)
                }
                .buttonStyle(.plain)

                Text("Photograph your vehicle registration or the VIN plate, with the number plate visible. Only you can ever see this image.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            RuleRow(
                icon: "clock.badge.checkmark",
                title: "24-hour challenge window",
                detail: "Your claim is granted automatically if nobody else claims this plate first."
            )
            RuleRow(
                icon: "person.2.slash",
                title: "Competing claims pause everything",
                detail: "If someone else claims the same plate, both claims are frozen for review."
            )
            RuleRow(
                icon: "lock.shield",
                title: "Your proof stays private",
                detail: "Evidence is stored encrypted and is never shown to other users."
            )

            if let message = plates.errorMessage {
                Label(message, systemImage: "exclamationmark.circle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            PrimaryActionButton(
                title: "Submit claim",
                isBusy: plates.isBusy,
                isEnabled: evidence != nil
            ) {
                submit()
            }
        }
    }

    private func withdrawButton(_ claim: PlateClaim) -> some View {
        Button(role: .destructive) {
            Task {
                await plates.withdrawClaim(claim)
                dismiss()
            }
        } label: {
            Text("Withdraw claim")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.danger)
        }
        .disabled(plates.isBusy)
    }

    // MARK: - Actions

    private func loadEvidence(from item: PhotosPickerItem) {
        isLoadingImage = true
        Task {
            defer { isLoadingImage = false }
            guard let raw = try? await item.loadTransferable(type: Data.self) else { return }
            // Re-encode so oversized originals don't stall the upload.
            evidence = UIImage(data: raw)?.jpegData(compressionQuality: 0.7) ?? raw
        }
    }

    private func submit() {
        guard let evidence, let userID = auth.userID else { return }
        Task {
            let claim = await plates.submitClaim(
                roomKey: roomKey,
                userID: userID,
                evidence: evidence,
                coordinate: location.lastLocation?.coordinate
            )
            if claim != nil { self.evidence = nil }
        }
    }
}

// MARK: - Pieces

private struct ClaimStatusCard: View {
    let claim: PlateClaim
    let isMine: Bool
    let now: Date

    private var tint: Color {
        switch claim.state {
        case .verified: return Theme.accent
        case .contested: return Theme.danger
        case .pending: return Theme.cyan
        default: return Theme.textSecondary
        }
    }

    private var icon: String {
        switch claim.state {
        case .verified: return "checkmark.seal.fill"
        case .contested: return "exclamationmark.triangle.fill"
        case .pending: return "hourglass"
        default: return "questionmark.circle"
        }
    }

    private var title: String {
        switch claim.state {
        case .verified: return isMine ? "You own this plate" : "Claimed by someone else"
        case .contested: return "Claim contested"
        case .pending: return "Claim under review"
        default: return "No active claim"
        }
    }

    private var detail: String {
        switch claim.state {
        case .verified:
            return isMine
                ? "You approve everyone who joins this plate's conversation."
                : "The verified owner decides who can join this conversation."
        case .contested:
            return "Someone else claimed this plate too. Both claims are frozen until they're reviewed."
        case .pending:
            return "Your claim is granted automatically when the challenge window closes, unless someone else claims this plate first."
        default:
            return ""
        }
    }

    /// Live countdown to the end of the challenge window.
    private var countdown: String? {
        guard claim.state == .pending, let verifyAfter = claim.verifyAfter else { return nil }
        let remaining = verifyAfter.timeIntervalSince(now)
        guard remaining > 0 else { return "Finishing up…" }

        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        let seconds = Int(remaining) % 60
        if hours > 0 { return String(format: "%dh %02dm left", hours, minutes) }
        if minutes > 0 { return String(format: "%dm %02ds left", minutes, seconds) }
        return String(format: "%ds left", seconds)
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(tint)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    if let countdown {
                        Text(countdown)
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(tint)
                    }
                }
                Spacer()
            }

            Text(detail)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(tint.opacity(0.3), lineWidth: 1)
        )
    }
}

private struct EvidenceWell: View {
    let data: Data?
    let isLoading: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surfaceElevated)
                .frame(height: 180)

            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(alignment: .bottomTrailing) {
                        Label("Change", systemImage: "photo")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.background)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Theme.accent, in: Capsule())
                            .padding(10)
                    }
                    .allowsHitTesting(false)
            } else if isLoading {
                ProgressView().tint(Theme.accent)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "doc.viewfinder")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(Theme.accent)
                    Text("Add a photo of your registration")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.accent.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
        )
    }
}

private struct RuleRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.cyan)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}
