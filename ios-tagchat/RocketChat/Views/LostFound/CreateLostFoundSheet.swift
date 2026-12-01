//
//  CreateLostFoundSheet.swift
//  RocketChat
//

import SwiftUI
import PhotosUI
import CoreLocation
#if canImport(UIKit)
import UIKit
#endif

struct CreateLostFoundSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(LocationService.self) private var location
    @Environment(LostFoundService.self) private var lostFound
    @Environment(AuthService.self) private var auth

    @State private var kind: LostFoundKind = .lost
    @State private var title: String = ""
    @State private var detail: String = ""
    @State private var placeName: String?
    @State private var photoSelection: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var isLoadingPhoto: Bool = false
    @State private var isSaving: Bool = false
    @FocusState private var titleFocused: Bool

    private var canPublish: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && location.lastLocation != nil
            && auth.userID != nil
            && !isLoadingPhoto
    }

    private var uploadPhase: PhotoUploadPhase {
        lostFound.uploadPhase
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.backgroundGradient.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        intentPicker
                        titleField
                        detailField
                        photoField
                        locationRow
                        lifespanNote
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 90)
                }

                VStack {
                    Spacer()
                    VStack(spacing: 12) {
                        // Without a photo there's no preview to overlay, so the
                        // slim track carries the status instead.
                        if uploadPhase.isActive && photoData == nil {
                            PublishProgressBar(phase: uploadPhase, tint: kind.tint)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        PrimaryActionButton(
                            title: uploadPhase.actionLabel
                                ?? (kind == .lost ? "Post what you lost" : "Post what you found"),
                            isBusy: isSaving,
                            isEnabled: canPublish,
                            action: publish
                        )
                    }
                    .animation(.easeInOut(duration: 0.25), value: uploadPhase.isActive)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                    .background(
                        LinearGradient(colors: [.clear, Theme.background], startPoint: .top, endPoint: .bottom)
                            .frame(height: 120)
                            .allowsHitTesting(false),
                        alignment: .bottom
                    )
                }
            }
            .navigationTitle("Lost & Found")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary)
                        // Backing out mid-upload would strand the photo in
                        // storage with no row pointing at it.
                        .disabled(isSaving)
                }
            }
            .alert(
                "Couldn't post that",
                isPresented: Binding(
                    get: { lostFound.errorMessage != nil },
                    set: { if !$0 { lostFound.errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { lostFound.errorMessage = nil }
            } message: {
                Text(lostFound.errorMessage ?? "")
            }
        }
        .preferredColorScheme(.dark)
        .task {
            location.refresh()
            titleFocused = true
            if let fix = location.lastLocation {
                placeName = await location.placeName(for: fix)
            }
        }
        .task(id: photoSelection) {
            await loadPickedPhoto()
        }
        .onDisappear { lostFound.resetUploadProgress() }
    }

    // MARK: - Intent

    private var intentPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Which is it?")

            HStack(spacing: 10) {
                ForEach(LostFoundKind.allCases) { option in
                    Button {
                        withAnimation(.spring(duration: 0.3)) { kind = option }
                        #if canImport(UIKit)
                        UISelectionFeedbackGenerator().selectionChanged()
                        #endif
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: option.systemImage)
                                .font(.system(size: 19, weight: .semibold))
                            Text(option.intentTitle)
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(kind == option ? Theme.background : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            kind == option
                                ? AnyShapeStyle(option.tint)
                                : AnyShapeStyle(Theme.surfaceElevated),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Text

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(kind == .lost ? "What did you lose?" : "What did you find?")

            TextField(
                "",
                text: $title,
                prompt: Text(kind.titlePrompt).foregroundStyle(Theme.textTertiary),
                axis: .vertical
            )
            .focused($titleFocused)
            .font(.body)
            .foregroundStyle(Theme.textPrimary)
            .lineLimit(1...3)
            .padding(14)
            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var detailField: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Add detail (optional)")

            TextField(
                "",
                text: $detail,
                prompt: Text(kind.bodyPrompt).foregroundStyle(Theme.textTertiary),
                axis: .vertical
            )
            .font(.subheadline)
            .foregroundStyle(Theme.textPrimary)
            .lineLimit(2...5)
            .padding(14)
            .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Photo

    private var photoField: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Photo (optional)")

            if let photoData, let preview = image(from: photoData) {
                Color(Theme.surfaceElevated)
                    .frame(height: 190)
                    .overlay {
                        preview
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .allowsHitTesting(false)
                    }
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay {
                        if uploadPhase.isActive {
                            ZStack {
                                Color.black.opacity(0.45)
                                PhotoUploadProgressRing(phase: uploadPhase, tint: kind.tint)
                            }
                            .clipShape(.rect(cornerRadius: 14))
                            .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.25), value: uploadPhase.isActive)
                    .overlay(alignment: .topTrailing) {
                        if !uploadPhase.isActive {
                            Button {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    self.photoData = nil
                                    photoSelection = nil
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundStyle(Theme.textPrimary)
                                    .padding(8)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .padding(10)
                            .accessibilityLabel("Remove photo")
                        }
                    }
            } else {
                PhotosPicker(selection: $photoSelection, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 10) {
                        Image(systemName: isLoadingPhoto ? "arrow.triangle.2.circlepath" : "camera.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(kind.tint)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(isLoadingPhoto ? "Preparing photo…" : "Add a photo")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("Makes an item far easier to recognise.")
                                .font(.caption2)
                                .foregroundStyle(Theme.textTertiary)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .background(Theme.surfaceElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(isLoadingPhoto)
            }

            Label(
                "Photos are stripped of location data and hidden from anyone not signed in.",
                systemImage: "lock.shield.fill"
            )
            .font(.caption2)
            .foregroundStyle(Theme.textTertiary)
        }
    }

    // MARK: - Location & lifespan

    private var locationRow: some View {
        HStack(spacing: 10) {
            Image(systemName: location.lastLocation == nil ? "location.slash.fill" : "location.fill")
                .font(.system(size: 14))
                .foregroundStyle(location.lastLocation == nil ? Theme.danger : Theme.cyan)

            VStack(alignment: .leading, spacing: 2) {
                Text(location.lastLocation == nil ? "Waiting for your location" : (placeName ?? "Current location"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                Text(location.lastLocation == nil
                     ? "Items are pinned where you stand."
                     : kind.locationHint)
                    .font(.caption2)
                    .foregroundStyle(Theme.textTertiary)
            }

            Spacer()

            if location.lastLocation == nil {
                Button("Enable") { location.requestPermission() }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var lifespanNote: some View {
        HStack(spacing: 10) {
            Image(systemName: "infinity")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accent)

            Text("Unlike street drops, this stays up until you close it or you both confirm it made it home.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Actions

    private func image(from data: Data) -> Image? {
        #if canImport(UIKit)
        guard let uiImage = UIImage(data: data) else { return nil }
        return Image(uiImage: uiImage)
        #else
        return nil
        #endif
    }

    private func loadPickedPhoto() async {
        guard let photoSelection else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }

        do {
            photoData = try await photoSelection.loadTransferable(type: Data.self)
        } catch {
            print("photo load failed: \(error)")
            lostFound.errorMessage = "Couldn't read that photo. Try another one."
            photoData = nil
        }
    }

    private func publish() {
        guard let userID = auth.userID, let fix = location.lastLocation else { return }
        isSaving = true

        Task {
            defer { isSaving = false }
            let created = await lostFound.createItem(
                authorID: userID,
                kind: kind,
                title: title,
                body: detail,
                photo: photoData,
                coordinate: fix.coordinate
            )
            if created != nil { dismiss() }
        }
    }
}
