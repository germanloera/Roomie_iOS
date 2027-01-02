//
//  ContactVisibilityViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Si los roomies del usuario en sesión ven su teléfono y contactos de emergencia.
@Observable
@MainActor
public final class ContactVisibilityViewModel {
    private let repository: any SupabaseRepositoryProtocol
    private let sessionManager: UserSessionManager

    /// Valor que se está guardando; se descarta si falla.
    private var draft: Bool?
    public var errorMessage: String?

    public init(
        repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        sessionManager: UserSessionManager? = nil
    ) {
        self.repository = repository
        self.sessionManager = sessionManager ?? .shared
    }

    private var user: User? { sessionManager.loadedUser }

    public var isVisible: Bool { draft ?? user?.contactVisible ?? false }
    /// Mientras guarda no admite otro cambio: las respuestas podrían llegar en otro orden.
    public var canEdit: Bool { user != nil && draft == nil }

    /// Por si la primera carga del usuario falló.
    public func load() async {
        if user == nil { await sessionManager.refreshIfAuthenticated() }
    }

    public func setVisible(_ isOn: Bool) {
        guard canEdit, let userId = user?.id else { return }
        draft = isOn
        Task {
            defer { draft = nil }
            do {
                let saved = try await repository.updateContactVisible(userId: userId, visible: isOn)
                // La sesión pudo cambiar mientras tanto
                if user?.id == userId { sessionManager.updateLocalUser(saved) }
            } catch {
                e("ContactVisibilityViewModel -> setVisible", error: error)
                errorMessage = L10n.string("settings.notifications.error.save")
            }
        }
    }
}
