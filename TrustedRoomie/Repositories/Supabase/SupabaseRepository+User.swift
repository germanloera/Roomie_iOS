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
}

public extension SupabaseRepository {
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

    /// Actualiza los datos personales del usuario en la tabla `users`
    /// y opcionalmente los guarda en persistencia local.
    func updateUserData(_ newData: User, saveLocally: Bool) async throws {
        let client = await provider.awaitClient()
        let payload = UserUpdatePayload(
            email: newData.email,
            name: newData.name,
            nickname: newData.nickname,
            phone: newData.phone
        )
        try await client
            .from("users")
            .update(payload)
            .eq("id", value: newData.id)
            .execute()

        if saveLocally {
            try await persistence.save(newData, forKey: PersistenceKeys.currentUser)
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
        return try await persistence.resolve(forKey: PersistenceKeys.userReviews(userId: userId)) {
            let client = await provider.awaitClient()
            let reviews : [Review] = try await client.from("reviews")
                .select()
                .eq("target_user_id", value: userId)
                .execute()
                .value
            return reviews
            
        }
        
        
        
    }
}
