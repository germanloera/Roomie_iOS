//
//  SupabaseRepository+Invitations.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Motivos por los que el servidor rechaza una invitación. El `rawValue` es el texto que envía `feature_invitations.sql`.
nonisolated public enum InvitationError: String, LocalizedError, CaseIterable {
    case notAllowed = "not_allowed"
    case invalidTerms = "invalid_terms"
    case alreadyHoused = "already_housed"
    case alreadyInvited = "invitation_pending"
    case notPending = "invitation_not_pending"
    case noSpots = "no_spots"

    public var errorDescription: String? {
        L10n.string("invitation.error.\(rawValue)")
    }
}

public extension SupabaseRepository {
    private static var invitationColumns: String {
        "*, users:user_profiles!recipient_user_id(name, nickname), titular:user_profiles!titular_user_id(name, nickname)"
    }

    /// Todas las invitaciones para vivir en la propiedad, de cualquiera de sus anuncios, de la más reciente a la más antigua.
    func getPropertyInvitations(propertyId: String) async throws -> [Invitation] {
        let client = await provider.awaitClient()
        return try await client
            .from("invitations")
            .select("*, users:user_profiles!recipient_user_id(name, nickname), listings!inner(property_id)")
            .eq("listings.property_id", value: propertyId.lowercased())
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    /// Invitación con sus dos usuarios, o nil si no existe o no es del usuario actual.
    func getInvitation(id: String) async throws -> Invitation? {
        let client = await provider.awaitClient()
        let result: [Invitation] = try await client
            .from("invitations")
            .select(Self.invitationColumns)
            .eq("id", value: id.lowercased())
            .limit(1)
            .execute()
            .value
        return result.first
    }

    /// Invitación sin responder de un anuncio para alguno de los participantes del chat.
    func getPendingInvitation(listingId: String, recipientIds: [String]) async throws -> Invitation? {
        let client = await provider.awaitClient()
        let result: [Invitation] = try await client
            .from("invitations")
            .select(Self.invitationColumns)
            .eq("listing_id", value: listingId.lowercased())
            .in("recipient_user_id", values: recipientIds.map { $0.lowercased() })
            .eq("status", value: InvitationStatusEnum.pendiente.rawValue)
            .limit(1)
            .execute()
            .value
        return result.first
    }

    func sendInvitation(_ invitation: NewInvitation) async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: InvitationError.self) {
            try await client.rpc("send_invitation", params: invitation).execute()
        }
    }

    /// Al aceptar, el servidor también crea la ocupación y cambia el rol a `TENANT`.
    func respondInvitation(id: String, accept: Bool) async throws {
        struct Params: Encodable {
            let p_invitation_id: String
            let p_accept: Bool
        }
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: InvitationError.self) {
            try await client
                .rpc("respond_invitation", params: Params(p_invitation_id: id.lowercased(), p_accept: accept))
                .execute()
        }
    }

    /// El servidor borra la invitación: no hay un estado "cancelada".
    func cancelInvitation(id: String) async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: InvitationError.self) {
            try await client.rpc("cancel_invitation", params: ["p_invitation_id": id.lowercased()]).execute()
        }
    }

    /// Convierte el texto que envía una función del servidor en su error de la app.
    internal static func translatingErrors<E: Error & RawRepresentable<String>, T>(
        to type: E.Type,
        _ operation: () async throws -> T
    ) async throws {
        do {
            _ = try await operation()
        } catch let error as PostgrestError {
            throw E(rawValue: error.message) ?? error
        }
    }
}
