//
//  PlateReading.swift
//  RocketChat
//
//  Turning raw camera text into a plate-shaped reading.
//

import Foundation

/// One thing the camera is currently reading, scored by how much it looks like
/// a plate.
///
/// The scanner sees everything in frame at once — plate number, state name,
/// registration sticker, dealer frame, bumper slogan — so each reading is
/// scored and the strongest one wins rather than whichever arrived first.
nonisolated struct ScanCandidate: Equatable, Sendable {
    /// Cleaned value shown to the user and used to build the room key.
    let display: String
    /// What the camera actually transcribed, kept for classification.
    let raw: String
    let kind: TagKind
    let score: Int
}

nonisolated enum PlateReading {
    /// Longest plausible plate, ignoring spaces and dashes. Anything longer is
    /// a slogan or a sign, not a plate number.
    private static let maxPlateLength = 8
    private static let minPlateLength = 2

    /// Text that shows up *around* plate numbers and must never be mistaken for
    /// one. Compared after spaces are stripped, so "NEW YORK" arrives as
    /// "NEWYORK". Names longer than `maxPlateLength` are already excluded by
    /// length and left out here.
    private static let decorations: Set<String> = [
        // State and province names short enough to survive the length check
        "ALABAMA", "ALASKA", "ARIZONA", "FLORIDA", "GEORGIA", "HAWAII", "IDAHO",
        "ILLINOIS", "INDIANA", "IOWA", "KANSAS", "MAINE", "MICHIGAN", "MISSOURI",
        "MONTANA", "NEVADA", "NEWYORK", "OHIO", "OKLAHOMA", "OREGON", "TEXAS",
        "UTAH", "VERMONT", "VIRGINIA", "WYOMING", "ONTARIO", "QUEBEC", "ALBERTA",
        // Slogan fragments
        "SUNSHINE", "GARDEN", "EMPIRE", "GOLDEN", "LIBERTY", "GRAND", "CANYON",
        "STATE", "STATES", "STATEOF", "STATEOFF", "STAR", "LONESTAR", "USA",
        // Registration stickers and frames
        "DMV", "EXP", "EXPIRES", "PLATE", "TAG", "TAGS", "REG", "VALID", "AUTO",
        "MOTORS", "DEALER", "SALES", "LEASE", "RENTAL", "TRUCK", "COM", "WWW",
        "JAN", "FEB", "MAR", "APR", "MAY", "JUN",
        "JUL", "AUG", "SEP", "OCT", "NOV", "DEC",
    ]

    /// Strip a raw transcript down to plate characters: uppercase letters and
    /// digits only.
    ///
    /// Normalising here also fixes a matching bug: the room key keeps
    /// punctuation, so "7ABC-123" and "7ABC 123" used to open two different
    /// rooms for the same car. Both now reduce to "7ABC123".
    static func normalizedPlate(_ raw: String) -> String {
        String(
            raw.uppercased()
                .filter { $0.isLetter || $0.isNumber }
                .prefix(maxPlateLength)
        )
    }

    /// Score a transcript as a possible plate. Returns `nil` when it clearly
    /// isn't one.
    static func plateCandidate(from raw: String) -> ScanCandidate? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let compact = trimmed.uppercased().filter { $0.isLetter || $0.isNumber }
        guard (minPlateLength...maxPlateLength).contains(compact.count) else { return nil }

        var score = 0

        // A letters-and-digits mix is the strongest plate signal. Pure letters
        // or pure digits stay possible — vanity plates exist — but rank lower.
        let hasDigit = compact.contains { $0.isNumber }
        let hasLetter = compact.contains { $0.isLetter }
        score += (hasDigit && hasLetter) ? 40 : 10

        // Most plates land at 5-7 characters.
        switch compact.count {
        case 5...7: score += 25
        case 4, 8: score += 10
        default: break
        }

        // Plate numbers are one token; slogans run to several words.
        switch trimmed.split(separator: " ").count {
        case 1: score += 20
        case 2: score += 8
        default: score -= 15
        }

        // Plates are stamped in caps. Mixed case means a sign or a slogan.
        let letters = trimmed.filter { $0.isLetter }
        if !letters.isEmpty {
            score += letters.allSatisfy { $0.isUppercase } ? 15 : -10
        }

        // Known surrounding text is disqualified outright.
        if decorations.contains(compact) { return nil }
        let words = trimmed.split(separator: " ").map { String($0).uppercased() }
        if words.contains(where: { decorations.contains($0) }) { score -= 40 }

        guard score > 0 else { return nil }

        return ScanCandidate(
            display: compact,
            raw: trimmed,
            kind: .licensePlate,
            score: score
        )
    }

    /// Wrap a decoded barcode / QR payload.
    ///
    /// Scored above any plate: a code is an exact machine-readable value the
    /// user had to deliberately aim at, so it beats a heuristic text guess when
    /// both are in frame. Aiming at a plate instead stays possible by tapping it.
    static func codeCandidate(from payload: String) -> ScanCandidate? {
        let trimmed = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return ScanCandidate(display: trimmed, raw: trimmed, kind: .qrCode, score: 200)
    }

    /// Fall back to a sign / free-text reading when the transcript is too long
    /// or too wordy to be a plate.
    static func textCandidate(from raw: String) -> ScanCandidate? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return nil }

        let isSign = trimmed.count <= 40
        return ScanCandidate(
            display: trimmed,
            raw: trimmed,
            kind: isSign ? .sign : .text,
            // Deliberately weak: only wins when nothing plate-shaped is in view.
            score: 5
        )
    }

    /// Best reading from everything currently in frame.
    ///
    /// Ties break toward the longer value, which is what stops a half-resolved
    /// "7AB" from beating the finished "7ABC123" as the transcript sharpens.
    static func best(of candidates: [ScanCandidate]) -> ScanCandidate? {
        candidates.max { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score < rhs.score }
            return lhs.display.count < rhs.display.count
        }
    }

    /// Classify a single transcript, preferring a plate reading.
    static func candidate(fromText raw: String) -> ScanCandidate? {
        plateCandidate(from: raw) ?? textCandidate(from: raw)
    }
}
