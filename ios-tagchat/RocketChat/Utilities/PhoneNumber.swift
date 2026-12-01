//
//  PhoneNumber.swift
//  RocketChat
//
//  Turns messy address-book strings into E.164 candidates and hashes them the
//  same way the server does, so contact matching never uploads a phone number.
//

import Foundation
import CryptoKit

nonisolated enum PhoneNumber {
    /// SHA-256 of an E.164 string, lowercase hex.
    ///
    /// Deliberately unpeppered: the server computes the identical digest when a
    /// number is verified, which is what lets the client ask "which of these
    /// hashes are on the app?" without ever sending a real number.
    static func hash(_ e164: String) -> String {
        let digest = SHA256.hash(data: Data(e164.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// Every plausible E.164 form of a raw user- or address-book-supplied string.
    ///
    /// A leading `+` is authoritative and yields exactly one candidate. Anything
    /// else is ambiguous — a national number needs a country code we can only
    /// guess from the device region — so we return each reasonable reading and
    /// let the directory lookup decide which one actually exists.
    static func candidates(for raw: String, defaultCallingCode: String? = deviceCallingCode) -> [String] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let hadPlus = trimmed.hasPrefix("+")
        let digits = trimmed.filter(\.isNumber)
        guard !digits.isEmpty else { return [] }

        var results: [String] = []

        func add(_ value: String) {
            let count = value.count - 1
            guard count >= 8, count <= 15, !results.contains(value) else { return }
            results.append(value)
        }

        if hadPlus {
            add("+\(digits)")
            return results
        }

        // 00 is the international access prefix in most of the world.
        if digits.hasPrefix("00") {
            add("+\(digits.dropFirst(2))")
        }

        if let code = defaultCallingCode, !code.isEmpty {
            // Strip a national trunk prefix ("0" in most countries) before
            // qualifying with the country code.
            let national = String(digits.drop(while: { $0 == "0" }))
            if !national.isEmpty, national.count <= 11 {
                add("+\(code)\(national)")
            }
        }

        // The number may already carry its country code without the plus.
        add("+\(digits)")

        return results
    }

    /// Display form used when we only have the raw string to show.
    static func pretty(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unknown number" : trimmed
    }

    /// Calling code for the device's current region, when we know one.
    static var deviceCallingCode: String? {
        guard let region = Locale.current.region?.identifier.uppercased() else { return nil }
        return callingCodes[region]
    }

    /// ISO 3166-1 alpha-2 region to E.164 country calling code. Covers the
    /// markets the app is likely to see; an unknown region simply means national
    /// numbers are only matched in their already-international forms.
    private static let callingCodes: [String: String] = [
        "AE": "971", "AR": "54", "AT": "43", "AU": "61", "BD": "880", "BE": "32",
        "BG": "359", "BH": "973", "BR": "55", "CA": "1", "CH": "41", "CL": "56",
        "CN": "86", "CO": "57", "CR": "506", "CY": "357", "CZ": "420", "DE": "49",
        "DK": "45", "DO": "1", "DZ": "213", "EC": "593", "EE": "372", "EG": "20",
        "ES": "34", "FI": "358", "FR": "33", "GB": "44", "GE": "995", "GH": "233",
        "GR": "30", "GT": "502", "HK": "852", "HR": "385", "HU": "36", "ID": "62",
        "IE": "353", "IL": "972", "IN": "91", "IQ": "964", "IS": "354", "IT": "39",
        "JM": "1", "JO": "962", "JP": "81", "KE": "254", "KR": "82", "KW": "965",
        "KZ": "7", "LB": "961", "LK": "94", "LT": "370", "LU": "352", "LV": "371",
        "MA": "212", "MX": "52", "MY": "60", "NG": "234", "NL": "31", "NO": "47",
        "NZ": "64", "OM": "968", "PA": "507", "PE": "51", "PH": "63", "PK": "92",
        "PL": "48", "PR": "1", "PT": "351", "PY": "595", "QA": "974", "RO": "40",
        "RS": "381", "RU": "7", "SA": "966", "SE": "46", "SG": "65", "SI": "386",
        "SK": "421", "TH": "66", "TN": "216", "TR": "90", "TW": "886", "UA": "380",
        "US": "1", "UY": "598", "VE": "58", "VN": "84", "ZA": "27",
    ]
}
