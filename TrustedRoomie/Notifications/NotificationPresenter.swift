//
//  NotificationPresenter.swift
//  TrustedRoomie
//

import Foundation
import UserNotifications

/// Aviso que sigue en el Centro de notificaciones.
nonisolated public struct DeliveredNotification: Sendable {
    /// Lo asigna iOS; no es el id de la fila.
    public let requestId: String
    public let message: PushMessage
}

/// Lo que se usa de `UNUserNotificationCenter`.
@MainActor
public protocol NotificationCenterClient {
    func setCategories(_ categories: Set<UNNotificationCategory>)
    func delivered() async -> [DeliveredNotification]
    func removeDelivered(requestIds: [String])
    func removeAllDelivered()
}

public struct SystemNotificationCenter: NotificationCenterClient {
    private var center: UNUserNotificationCenter { .current() }

    public init() {}

    public func setCategories(_ categories: Set<UNNotificationCategory>) {
        center.setNotificationCategories(categories)
    }

    public func delivered() async -> [DeliveredNotification] {
        await withCheckedContinuation { continuation in
            center.getDeliveredNotifications { @Sendable notifications in
                // Se convierte aquí: UNNotification no puede cruzar de hilo.
                continuation.resume(returning: notifications.map {
                    DeliveredNotification(
                        requestId: $0.request.identifier,
                        message: PushMessage(userInfo: $0.request.content.userInfo)
                    )
                })
            }
        }
    }

    public func removeDelivered(requestIds: [String]) {
        center.removeDeliveredNotifications(withIdentifiers: requestIds)
    }

    public func removeAllDelivered() {
        center.removeAllDeliveredNotifications()
    }
}

/// Registra el botón de los avisos y los retira del Centro de notificaciones.
@MainActor
public final class NotificationPresenter {
    public static let shared = NotificationPresenter()

    /// Debe coincidir con `category` en la Edge Function `push`.
    public static let category = "ROOMIES_NOTIFICATION"
    public static let markReadAction = "MARK_AS_READ"

    private let center: any NotificationCenterClient

    public init(center: (any NotificationCenterClient)? = nil) {
        self.center = center ?? SystemNotificationCenter()
    }

    public func registerCategory() {
        // Sin `.foreground`: no abre la app.
        let markRead = UNNotificationAction(
            identifier: Self.markReadAction,
            title: L10n.string("notifications.action.mark_read")
        )
        center.setCategories([
            UNNotificationCategory(identifier: Self.category, actions: [markRead], intentIdentifiers: [])
        ])
    }

    public func cancel(notificationId: String) async {
        let id = notificationId.lowercased()
        await cancel { $0.notificationId == id }
    }

    /// Retira los avisos de una conversación, estén o no en la bandeja ya cargada.
    public func cancelChat(_ chatId: String) async {
        let id = chatId.lowercased()
        await cancel { $0.chatId == id }
    }

    public func cancelAll() {
        center.removeAllDelivered()
    }

    private func cancel(where matches: (PushMessage) -> Bool) async {
        let ids = await center.delivered().filter { matches($0.message) }.map(\.requestId)
        if !ids.isEmpty { center.removeDelivered(requestIds: ids) }
    }
}
