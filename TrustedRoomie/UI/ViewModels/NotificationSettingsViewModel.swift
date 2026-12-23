//
//  NotificationSettingsViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Preferencias de avisos del usuario en sesión.
@Observable
@MainActor
public final class NotificationSettingsViewModel {
    private let repository: any SupabaseRepositoryProtocol
    private let sessionManager: UserSessionManager

    /// Valor que se está guardando; se descarta si falla.
    private var draft: (push: Bool, email: Bool)?
    public var errorMessage: String?

    public init(
        repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        sessionManager: UserSessionManager? = nil
    ) {
        self.repository = repository
        self.sessionManager = sessionManager ?? .shared
    }

    private var user: User? { sessionManager.loadedUser }

    public var pushEnabled: Bool { draft?.push ?? user?.pushNotificationsEnabled ?? false }
    public var emailEnabled: Bool { draft?.email ?? user?.emailNotificationsEnabled ?? false }
    /// Mientras guarda no admite otro cambio: las respuestas podrían llegar en otro orden.
    public var canEdit: Bool { user != nil && draft == nil }

    /// Por si la primera carga del usuario falló.
    public func load() async {
        if user == nil { await sessionManager.refreshIfAuthenticated() }
    }

    public func setPush(_ isOn: Bool) {
        save(push: isOn, email: emailEnabled)
    }

    public func setEmail(_ isOn: Bool) {
        save(push: pushEnabled, email: isOn)
    }

    private func save(push: Bool, email: Bool) {
        guard canEdit, let userId = user?.id else { return }
        draft = (push, email)
        Task {
            defer { draft = nil }
            do {
                let saved = try await repository.updateNotificationPreferences(userId: userId, push: push, email: email)
                // La sesión pudo cambiar mientras tanto
                if user?.id == userId { sessionManager.updateLocalUser(saved) }
            } catch {
                e("NotificationSettingsViewModel -> save", error: error)
                errorMessage = L10n.string("settings.notifications.error.save")
            }
        }
    }
}
