//
//  SupabaseRepository+User.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation
import Supabase

private struct UserUpdatePayload: Encodable {
    let email: String
    let name: String
    let nickname: String?
    let phone: String?
    let contactVisible: Bool
    let pushNotificationsEnabled: Bool
    let emailNotificationsEnabled: Bool

    enum CodingKeys: String, CodingKey {
        case email
        case name
        case nickname
        case phone
        case contactVisible = "contact_visible"
        case pushNotificationsEnabled = "push_notifications_enabled"
        case emailNotificationsEnabled = "email_notifications_enabled"
    }
}

/// Motivo por el que el servidor no elimina la cuenta.
nonisolated public enum DeleteAccountError: String, LocalizedError, CaseIterable {
    case hasTenants = "has_tenants"

    public var errorDescription: String? {
        L10n.string("settings.delete_account.\(rawValue)")
    }
}

public extension SupabaseRepository {
    /// Verifica de forma segura si Supabase está listo y existe una sesión autenticada (no anónima).
    func hasActiveAuthenticatedSession() async -> Bool {
        let state = await provider.initialize()
        guard case .ready = state else {
            return false
        }
        let client = await provider.awaitClient()
        if let currentSession = client.auth.currentSession {
            return !currentSession.user.isAnonymous
        }
        if let session = try? await client.auth.session {
            return !session.user.isAnonymous
        }
        return false
    }

    /// Consulta la tabla `users` para obtener los datos del usuario actual (registro único),
    /// o los recupera de persistencia local según `policy`.
    func getCurrentUserData(policy: PersistencePolicy) async throws -> User {
        let provider = self.provider
        return try await persistence.resolve(forKey: PersistenceKeys.currentUser, policy: policy) {
            let client = await provider.awaitClient()
            let authUserId: String
            if let currentUser = client.auth.currentUser {
                authUserId = currentUser.id.uuidString.lowercased()
            } else {
                let session = try await client.auth.session
                authUserId = session.user.id.uuidString.lowercased()
            }

            let user: User = try await client
                .from("users")
                .select()
                .eq("id", value: authUserId)
                .single()
                .execute()
                .value

            return user
        }
    }

    /// Filtra por `user_id` en la tabla `emergency_contacts` y retorna la lista de contactos.
    /// Si no existen registros, retorna dos contactos vacíos por defecto (idéntico al comportamiento en Android).
    func getEmergencyContacts(userId: String, policy: PersistencePolicy) async throws -> [EmergencyContact] {
        let provider = self.provider
        return try await persistence.resolve(
            forKey: PersistenceKeys.emergencyContacts(userId: userId),
            policy: policy
        ) {
            let client = await provider.awaitClient()
            let contacts: [EmergencyContact] = try await client
                .from("emergency_contacts")
                .select()
                .eq("user_id", value: userId)
                .execute()
                .value

            if contacts.isEmpty {
                return [
                    EmergencyContact(name: "", relation: "", phone: ""),
                    EmergencyContact(name: "", relation: "", phone: "")
                ]
            }
            return contacts
        }
    }

    /// Actualiza los datos personales y preferencias del usuario en la tabla `users`,
    /// retorna el registro actualizado desde base de datos y opcionalmente lo guarda en persistencia local.
    @discardableResult
    func updateUserData(_ newData: User, saveLocally: Bool) async throws -> User {
        let client = await provider.awaitClient()
        let targetUserId: String
        if let id = newData.id, !id.isEmpty {
            targetUserId = id.lowercased()
        } else if let currentUser = client.auth.currentUser {
            targetUserId = currentUser.id.uuidString.lowercased()
        } else {
            let session = try await client.auth.session
            targetUserId = session.user.id.uuidString.lowercased()
        }

        let payload = UserUpdatePayload(
            email: newData.email,
            name: newData.name,
            nickname: newData.nickname,
            phone: newData.phone,
            contactVisible: newData.contactVisible,
            pushNotificationsEnabled: newData.pushNotificationsEnabled,
            emailNotificationsEnabled: newData.emailNotificationsEnabled
        )
        let updatedUser: User = try await client
            .from("users")
            .update(payload)
            .eq("id", value: targetUserId)
            .select()
            .single()
            .execute()
            .value

        if saveLocally {
            try await persistence.save(updatedUser, forKey: PersistenceKeys.currentUser)
        }

        return updatedUser
    }

    /// Cambia el rol del usuario a `LEASEHOLDER`. Si ya lo es, no modifica nada.
    func markUserAsLeaseholder(userId: String) async throws {
        let client = await provider.awaitClient()
        try await client
            .from("users")
            .update(["role": UserRole.leaseholder.rawValue])
            .eq("id", value: userId.lowercased())
            .neq("role", value: UserRole.leaseholder.rawValue)
            .execute()
    }

    /// Elimina la cuenta de la sesión actual y su usuario de Auth. No borra los archivos de Storage.
    func deleteAccount() async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: DeleteAccountError.self) {
            try await client.rpc("delete_account").execute()
        }
    }

    /// Realiza un upsert de los contactos de emergencia en la tabla `emergency_contacts`
    /// y opcionalmente los guarda en persistencia local.
    func updateEmergencyContact(_ contacts: [EmergencyContact], saveLocally: Bool) async throws {
        let client = await provider.awaitClient()
        try await client
            .from("emergency_contacts")
            .upsert(contacts)
            .execute()

        if saveLocally, let userId = contacts.first(where: { !$0.userId.isEmpty })?.userId {
            try await persistence.save(contacts, forKey: PersistenceKeys.emergencyContacts(userId: userId))
        }
    }

    /// Consulta el historial de residencia del usuario en Supabase o en persistencia local según `policy`.
    func getUserHistory(userId: String, policy: PersistencePolicy) async throws -> [TenantResidenceHistory] {
        let provider = self.provider
        return try await persistence.resolve(
            forKey: PersistenceKeys.userHistory(userId: userId),
            policy: policy
        ) {
            let client = await provider.awaitClient()

            let history: [TenantResidenceHistory] =
            try await client
                .from("tenant_residence_history")
                .select()
                .eq("user_id", value: userId)
                .execute()
                .value

            return history
        }
    }
    
    /// Contiene todas las reviews del usuario
    func getUserReviews(userId: String, policy: PersistencePolicy) async throws -> [Review]{
        let provider = self.provider
        return try await persistence.resolve(forKey: PersistenceKeys.userReviews(userId: userId), policy: policy) {
            let client = await provider.awaitClient()
            let reviews : [Review] = try await client.from("reviews")
                .select("*, users:user_profiles!author_user_id(name, nickname)")
                .eq("target_user_id", value: userId)
                .execute()
                .value
            return reviews
            
        }
        
        
        
    }
}
