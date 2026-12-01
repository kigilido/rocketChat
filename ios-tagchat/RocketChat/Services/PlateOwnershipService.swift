//
//  PlateOwnershipService.swift
//  RocketChat
//
//  Claiming a license plate. A claim opens a challenge window: if nobody else
//  claims the same plate before it closes, the claimant becomes the verified
//  owner and their plate room switches to owner-approved membership.
//

import Foundation
import CoreLocation
import Supabase

@Observable
@MainActor
final class PlateOwnershipService {
    private(set) var claims: [String: PlateClaim] = [:]
    private(set) var isBusy: Bool = false
    var errorMessage: String?

    /// The caller's live claim on a plate room, if any.
    func claim(for roomKey: String) -> PlateClaim? { claims[roomKey] }

    /// Load the caller's claim plus any verified claim on this plate.
    ///
    /// RLS returns the caller's own rows and any verified row, so a plate owned
    /// by someone else comes back as a `verified` claim with a different
    /// `claimantId` — which is exactly what the UI needs to show a locked state.
    @discardableResult
    func refresh(roomKey: String) async -> PlateClaim? {
        do {
            // Let the server settle any claim whose window has closed before we read.
            try? await supabase.rpc("finalize_plate_claims").execute()

            let rows: [PlateClaim] = try await supabase
                .from("plate_claims")
                .select(PlateClaim.columns)
                .eq("room_key", value: roomKey)
                .not("status", operator: .in, value: "(\"withdrawn\",\"rejected\")")
                .order("created_at", ascending: false)
                .execute()
                .value

            // A verified owner outranks the caller's own pending row.
            let resolved = rows.first(where: { $0.state == .verified }) ?? rows.first
            if let resolved {
                claims[roomKey] = resolved
            } else {
                claims.removeValue(forKey: roomKey)
            }
            return resolved
        } catch {
            print("PlateOwnershipService.refresh failed: \(error)")
            return nil
        }
    }

    /// Upload proof of ownership, then open a claim over the plate.
    @discardableResult
    func submitClaim(
        roomKey: String,
        userID: UUID,
        evidence: Data,
        coordinate: CLLocationCoordinate2D?
    ) async -> PlateClaim? {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }

        // Path is <user_id>/... so storage RLS can derive ownership from it.
        let path = "\(userID.uuidString)/\(UUID().uuidString).jpg"

        do {
            try await supabase.storage
                .from("plate-evidence")
                .upload(path, data: evidence, options: FileOptions(contentType: "image/jpeg"))
        } catch {
            print("evidence upload failed: \(error)")
            errorMessage = "Couldn't upload your proof. Check your connection and try again."
            return nil
        }

        nonisolated struct Params: Encodable, Sendable {
            let p_room_key: String
            let p_evidence_path: String
            let p_lat: Double?
            let p_lng: Double?
        }

        do {
            let claim: PlateClaim = try await supabase
                .rpc("claim_plate", params: Params(
                    p_room_key: roomKey,
                    p_evidence_path: path,
                    p_lat: coordinate?.latitude,
                    p_lng: coordinate?.longitude
                ))
                .single()
                .execute()
                .value

            claims[roomKey] = claim
            return claim
        } catch {
            print("claim_plate failed: \(error)")
            // Clean up the orphaned upload so a retry doesn't pile up files.
            try? await supabase.storage.from("plate-evidence").remove(paths: [path])
            errorMessage = Self.claimErrorMessage(from: error)
            return nil
        }
    }

    /// Cancel a claim that hasn't been verified yet.
    func withdrawClaim(_ claim: PlateClaim) async {
        isBusy = true
        defer { isBusy = false }

        do {
            try await supabase
                .from("plate_claims")
                .update(ClaimWithdraw(status: "withdrawn"))
                .eq("id", value: claim.id)
                .execute()
            claims.removeValue(forKey: claim.roomKey)
        } catch {
            print("withdrawClaim failed: \(error)")
            errorMessage = "Couldn't withdraw that claim."
        }
    }

    /// Turn a Postgres exception into something worth reading on screen.
    private static func claimErrorMessage(from error: Error) -> String {
        let text = "\(error)"
        if text.contains("already has a verified owner") {
            return "This plate has already been claimed by someone else."
        }
        if text.contains("Only license plates") {
            return "Only license plates can be claimed."
        }
        if text.contains("Proof of ownership") {
            return "Add a photo of your registration or VIN to continue."
        }
        if text.contains("duplicate key") {
            return "You already have a claim open on this plate."
        }
        return "Couldn't submit your claim. Try again."
    }
}
