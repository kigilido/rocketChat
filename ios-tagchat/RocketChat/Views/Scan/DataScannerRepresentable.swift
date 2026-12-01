//
//  DataScannerRepresentable.swift
//  RocketChat
//

import SwiftUI
import VisionKit

/// Live camera scanner backed by VisionKit's `DataScannerViewController`.
///
/// Reports what it is currently reading through `liveReading` and only commits
/// when the user locks it in. Text recognition *streams* — early transcripts are
/// routinely partial ("7AB" before "7ABC123" resolves) — so committing on first
/// sight produced truncated plates and, because the room key is derived from the
/// value, put two people who scanned the same car in different rooms.
struct DataScannerRepresentable: UIViewControllerRepresentable {
    /// Strongest reading currently in frame, or `nil` while searching.
    @Binding var liveReading: ScanCandidate?
    /// Called when the user taps a specific item in the camera view.
    let onLock: (ScanCandidate) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(), .text()],
            // Plate characters are small and far away — worth the extra cost.
            qualityLevel: .accurate,
            // Read everything in frame so the plate can be picked out from the
            // state name, sticker and dealer frame around it.
            recognizesMultipleItems: true,
            // We draw our own reading panel; per-frame tracking of every text
            // blob on a car is wasted work.
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: false
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        context.coordinator.onLock = onLock
        context.coordinator.publish = { candidate in
            liveReading = candidate
        }

        guard !uiViewController.isScanning else { return }
        do {
            try uiViewController.startScanning()
        } catch {
            print("scanner failed to start: \(error.localizedDescription)")
        }
    }

    static func dismantleUIViewController(
        _ uiViewController: DataScannerViewController,
        coordinator: Coordinator
    ) {
        uiViewController.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onLock: onLock)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onLock: (ScanCandidate) -> Void
        var publish: ((ScanCandidate?) -> Void)?

        /// Everything currently in frame, keyed by item so refinements replace
        /// the earlier partial rather than competing with it.
        private var candidates: [RecognizedItem.ID: ScanCandidate] = [:]
        private var lastPublished: ScanCandidate?

        init(onLock: @escaping (ScanCandidate) -> Void) {
            self.onLock = onLock
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            // Tapping is an explicit choice — honour it over the scored winner.
            guard let candidate = Self.candidate(for: item) else { return }
            onLock(candidate)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            merge(allItems)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didUpdate updatedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            // The refinement pass the old implementation ignored entirely.
            merge(allItems)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didRemove removedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            merge(allItems)
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
        ) {
            candidates.removeAll()
            lastPublished = nil
            publish?(nil)
        }

        /// Rebuild the candidate set from what is in frame and publish the winner.
        private func merge(_ items: [RecognizedItem]) {
            var rebuilt: [RecognizedItem.ID: ScanCandidate] = [:]
            for item in items {
                if let candidate = Self.candidate(for: item) {
                    rebuilt[item.id] = candidate
                }
            }
            candidates = rebuilt

            let winner = PlateReading.best(of: Array(candidates.values))
            // Only nudge SwiftUI when the reading actually changed; recognition
            // fires far more often than the panel needs to redraw.
            guard winner != lastPublished else { return }
            lastPublished = winner
            publish?(winner)
        }

        private static func candidate(for item: RecognizedItem) -> ScanCandidate? {
            switch item {
            case .barcode(let barcode):
                guard let payload = barcode.payloadStringValue else { return nil }
                return PlateReading.codeCandidate(from: payload)
            case .text(let text):
                return PlateReading.candidate(fromText: text.transcript)
            @unknown default:
                return nil
            }
        }
    }
}
