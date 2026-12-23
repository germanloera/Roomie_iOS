//
//  PushHandler.swift
//  TrustedRoomie
//

import Foundation
import UserNotifications

/// Decide qué hacer con un aviso que llega con la app abierta: bandeja, banner y sistema.
@MainActor
public final class PushHandler {
    public static let shared = PushHandler()

    private let repository: any NotificationRepository
    private let inAppNotifier: InAppNotifier
    private let activeChat: ActiveChat
    private let currentUserId: () async -> String?

    public init(
        repository: (any NotificationRepository)? = nil,
        inAppNotifier: InAppNotifier? = nil,
        activeChat: ActiveChat? = nil,
        currentUserId: (() async -> String?)? = nil
    ) {
        self.repository = repository ?? NotificationRepositoryImpl.shared
        self.inAppNotifier = inAppNotifier ?? .shared
        self.activeChat = activeChat ?? .shared
        self.currentUserId = currentUserId ?? { await Self.sessionUserId() }
    }

    /// Devuelve cómo debe mostrarlo iOS.
    public func handle(_ message: PushMessage) async -> UNNotificationPresentationOptions {
        if message.title.isEmpty && message.subtitle.isEmpty { return [] }

        // Aviso rezagado de otra cuenta que usó este teléfono.
        if message.userId != nil {
            guard let userId = await currentUserId(), message.isFor(userId: userId) else {
                i("Push descartado: es para otro usuario")
                return []
            }
        }

        if let notification = message.notification { repository.onReceived(notification) }

        if activeChat.shows(message) {
            markAsRead(message)
            return []
        }

        return inAppNotifier.show(message) ? [.list] : [.banner, .list, .sound]
    }

    /// Tarea propia: iOS espera la respuesta de `handle` para mostrar el aviso.
    private func markAsRead(_ message: PushMessage) {
        guard let id = message.notificationId else { return }
        Task {
            do {
                try await repository.markAsRead(id: id)
            } catch {
                e("PushHandler -> markAsRead", error: error) // Queda sin leer en la bandeja
            }
        }
    }

    /// Usuario en sesión. Al arrancar puede tardar un momento en conocerse.
    private static func sessionUserId() async -> String? {
        let manager = UserSessionManager.shared
        for _ in 0..<30 {
            guard case .loading = manager.session else { break }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return manager.isAuthenticated ? manager.userId : nil
    }
}
