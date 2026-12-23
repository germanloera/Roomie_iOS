//
//  NotificationRepository.swift
//  TrustedRoomie
//

import Foundation

/// Única fuente de la lista de avisos y del contador de no leídos.
///
/// Los cambios se ven al instante; si Supabase falla, se deshacen y se lanza el error.
@MainActor
public protocol NotificationRepository: AnyObject {
    /// Del más reciente al más antiguo.
    var notifications: [Notification] { get }
    var unreadCount: Int { get }

    func refresh() async throws
    func markAsRead(id: String) async throws
    func markChatAsRead(chatId: String) async throws
    func markAllAsRead() async throws
    func delete(id: String) async throws
    /// Agrega un aviso recién llegado. No duplica ids.
    func onReceived(_ notification: Notification)
    func clear()
}
