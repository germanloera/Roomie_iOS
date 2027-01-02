//
//  SupabaseRepository+Notifications.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/8/26.
//

import Foundation
import Supabase

private let inboxLimit = 50

public extension SupabaseRepository {

    /// Cliente con una sesión válida. Sin ella, RLS no modifica ninguna fila y tampoco da error.
    private func clientWithSession() async throws -> SupabaseClient {
        let client = await provider.awaitClient()
        _ = try await client.auth.session
        return client
    }

    /// Usuario en sesión, en minúsculas, o nil si no hay ninguno.
    func currentUserId() async -> String? {
        let client = await provider.awaitClient()
        guard let user = client.auth.currentUser, !user.isAnonymous else { return nil }
        return user.id.uuidString.lowercased()
    }

    // MARK: - Bandeja

    /// Avisos más recientes del usuario, leídos y sin leer.
    func getNotifications(userId: String) async throws -> [Notification] {
        try await clientWithSession()
            .from("notifications")
            .select()
            .eq("user_id", value: userId.lowercased())
            .order("created_at", ascending: false)
            .order("id") // Orden fijo entre avisos creados a la vez
            .limit(inboxLimit)
            .execute()
            .value
    }

    func markAsRead(notificationId: String) async throws {
        try await clientWithSession()
            .from("notifications")
            .update(["is_read": true])
            .eq("id", value: notificationId.lowercased())
            .execute()
    }

    func markAllAsRead(userId: String) async throws {
        try await clientWithSession()
            .from("notifications")
            .update(["is_read": true])
            .eq("user_id", value: userId.lowercased())
            .eq("is_read", value: false)
            .execute()
    }

    func markChatNotificationsAsRead(userId: String, chatId: String) async throws {
        try await clientWithSession()
            .from("notifications")
            .update(["is_read": true])
            .eq("user_id", value: userId.lowercased())
            .eq("is_read", value: false)
            .eq("target_params->>chat_id", value: chatId.lowercased())
            .execute()
    }

    func deleteNotification(id: String) async throws {
        try await clientWithSession()
            .from("notifications")
            .delete()
            .eq("id", value: id.lowercased())
            .execute()
    }

    // MARK: - Dispositivo

    /// `token` es el Firebase Installation ID. Sin `p_platform`, el servidor lo guardaría como Android.
    func registerDeviceToken(_ token: String) async throws {
        try await clientWithSession()
            .rpc("register_device_token", params: ["p_token": token, "p_platform": "ios"])
            .execute()
    }

    func unregisterDeviceToken(_ token: String) async throws {
        try await clientWithSession()
            .rpc("unregister_device_token", params: ["p_token": token])
            .execute()
    }

    // MARK: - Preferencias

    /// Guarda solo las preferencias de avisos y devuelve el usuario actualizado.
    func updateNotificationPreferences(userId: String, push: Bool, email: Bool) async throws -> User {
        let user: User = try await clientWithSession()
            .from("users")
            .update(["push_notifications_enabled": push, "email_notifications_enabled": email])
            .eq("id", value: userId.lowercased())
            .select()
            .single()
            .execute()
            .value
        try? await persistence.save(user, forKey: PersistenceKeys.currentUser)
        return user
    }

    /// Guarda solo si sus roomies ven su teléfono y contactos de emergencia, y devuelve el usuario actualizado.
    func updateContactVisible(userId: String, visible: Bool) async throws -> User {
        let user: User = try await clientWithSession()
            .from("users")
            .update(["contact_visible": visible])
            .eq("id", value: userId.lowercased())
            .select()
            .single()
            .execute()
            .value
        try? await persistence.save(user, forKey: PersistenceKeys.currentUser)
        return user
    }
}
