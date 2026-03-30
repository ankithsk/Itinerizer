// InviteService.swift
// Itinerizer — Phase 2
// Generates shareable invite links and handles the accept-invite flow.
// Invite links use the format: itinerizer://invite?token=<uuid>&trip=<tripId>
// The token maps to a trip_invites row which expires after 7 days.

import Foundation
import Supabase

// MARK: - TripInvite model

struct TripInvite: Codable, Identifiable {
    let id: UUID
    let tripId: UUID
    let createdBy: UUID
    let token: String
    let expiresAt: Date
    var usedCount: Int

    enum CodingKeys: String, CodingKey {
        case id
        case tripId   = "trip_id"
        case createdBy = "created_by"
        case token
        case expiresAt = "expires_at"
        case usedCount = "used_count"
    }
}

// MARK: - InviteService

@MainActor
final class InviteService: ObservableObject {

    static let shared = InviteService()
    private let db = SupabaseService.shared

    // Deep-link scheme — matches Info.plist URL scheme
    static let scheme = "itinerizer"
    static let invitePath = "invite"

    private init() {}

    // MARK: - Generate invite link

    /// Creates a new invite token in Supabase and returns the shareable URL string.
    func createInviteLink(for trip: Trip) async throws -> String {
        guard let userId = await db.currentUserId else {
            throw AppError.notAuthenticated
        }

        let token = UUID().uuidString.lowercased()
        let invite = TripInvite(
            id: UUID(),
            tripId: trip.id,
            createdBy: userId,
            token: token,
            expiresAt: Date().addingTimeInterval(7 * 24 * 60 * 60), // 7 days
            usedCount: 0
        )
        try await db.insert(into: "trip_invites", values: invite)

        // Build universal link — falls back to custom scheme
        return "\(InviteService.scheme)://\(InviteService.invitePath)?token=\(token)&trip=\(trip.id.uuidString)"
    }

    // MARK: - Parse incoming URL

    /// Extracts token and tripId from a deep link URL.
    /// Returns nil if the URL is not a valid invite link.
    func parseInviteURL(_ url: URL) -> (token: String, tripId: UUID)? {
        guard
            url.scheme == InviteService.scheme,
            url.host == InviteService.invitePath,
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let token = components.queryItems?.first(where: { $0.name == "token" })?.value,
            let tripStr = components.queryItems?.first(where: { $0.name == "trip" })?.value,
            let tripId = UUID(uuidString: tripStr)
        else { return nil }
        return (token, tripId)
    }

    // MARK: - Accept invite

    /// Joins the trip associated with the invite token.
    /// Returns the Trip on success so the caller can navigate into it.
    func acceptInvite(token: String, tripId: UUID) async throws -> Trip {
        guard let userId = await db.currentUserId else {
            throw AppError.notAuthenticated
        }

        // 1. Fetch and validate the invite
        let invites: [TripInvite] = try await db.fetch(
            from: "trip_invites",
            filters: ["token": token, "trip_id": tripId.uuidString.lowercased()]
        )
        guard let invite = invites.first else {
            throw InviteError.invalidToken
        }
        guard invite.expiresAt > Date() else {
            throw InviteError.expired
        }

        // 2. Check if user is already a member (idempotent)
        let existing: [TripMember] = try await db.fetch(
            from: "trip_members",
            filters: [
                "trip_id": tripId.uuidString.lowercased(),
                "user_id": userId.uuidString.lowercased()
            ]
        )
        if existing.isEmpty {
            // 3. Insert membership
            let member = TripMember(
                id: UUID(), tripId: tripId, userId: userId,
                role: .member, joinedAt: Date()
            )
            try await db.insert(into: "trip_members", values: member)
        }

        // 4. Increment use count (best-effort — don't fail on this)
        try? await db.client
            .from("trip_invites")
            .update(["used_count": invite.usedCount + 1])
            .eq("id", value: invite.id.uuidString)
            .execute()

        // 5. Return the trip
        let trip: Trip = try await db.fetchById(from: "trips", id: tripId)
        return trip
    }
}

// MARK: - Invite Errors

enum InviteError: LocalizedError {
    case invalidToken
    case expired
    case alreadyMember

    var errorDescription: String? {
        switch self {
        case .invalidToken: return "This invite link is invalid."
        case .expired:      return "This invite link has expired."
        case .alreadyMember: return "You're already in this trip."
        }
    }
}
