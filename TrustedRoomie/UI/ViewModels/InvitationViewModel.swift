//
//  InvitationViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Detalle de una invitación. Quien la recibió puede responderla; el titular solo la consulta.
@Observable
@MainActor
public final class InvitationViewModel {
    public private(set) var invitation: Invitation?
    public private(set) var listing: ListingWithProperty?
    public private(set) var hasLoaded = false
    public private(set) var loadFailed = false
    public private(set) var isResponding = false
    public var errorMessage: String?

    private let id: String
    private let repository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    private let sessionManager: UserSessionManager

    public init(
        id: String,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        sessionManager: UserSessionManager? = nil
    ) {
        self.id = id
        self.repository = supabaseRepository
        self.authRepository = authRepository
        self.sessionManager = sessionManager ?? .shared
    }

    public var isRecipient: Bool {
        guard let invitation, let userId = sessionManager.userId else { return false }
        return invitation.recipientUserId.lowercased() == userId.lowercased()
    }

    public var canRespond: Bool { isRecipient && invitation?.status == .pendiente }

    public func load() async {
        loadFailed = false
        do {
            invitation = try await repository.getInvitation(id: id)
            if let invitation, listing == nil {
                listing = try await repository.getListing(id: invitation.listingId)
            }
            hasLoaded = true
        } catch {
            guard !Task.isCancelled else { return }
            e("InvitationViewModel -> load", error: error)
            loadFailed = invitation == nil
            hasLoaded = true
        }
        await refreshRoleIfAccepted()
    }

    /// Devuelve `true` si la invitación quedó aceptada.
    public func respond(accept: Bool) async -> Bool {
        guard canRespond, !isResponding else { return false }
        isResponding = true
        defer { isResponding = false }
        do {
            try await repository.respondInvitation(id: id, accept: accept)
            invitation?.status = accept ? .aceptada : .rechazada
            await refreshRoleIfAccepted()
        } catch {
            e("InvitationViewModel -> respond", error: error)
            errorMessage = (error as? InvitationError)?.errorDescription ?? L10n.string("invitation.error.respond")
            // La respuesta pudo guardarse aunque se perdiera la conexión.
            await load()
        }
        return accept && invitation?.status == .aceptada
    }

    /// El servidor ya cambió el rol; aquí se vuelve a leer para que aparezcan las pestañas de la casa.
    /// También se intenta al abrir una invitación aceptada, por si antes falló.
    private func refreshRoleIfAccepted() async {
        guard isRecipient, invitation?.status == .aceptada, sessionManager.userRole == .registered else { return }
        do {
            _ = try await authRepository.refreshSessionUser()
        } catch {
            e("InvitationViewModel -> refreshRoleIfAccepted", error: error)
        }
    }
}
