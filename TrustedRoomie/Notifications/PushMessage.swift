//
//  PushMessage.swift
//  TrustedRoomie
//

import Foundation

/// Aviso recibido de FCM. Usa las mismas claves que envía la Edge Function `push`.
nonisolated public struct PushMessage: Hashable, Sendable {
    /// Id de la fila en `notifications`. Nil si se envió desde la consola de Firebase.
    public var notificationId: String?
    public var userId: String?
    public var kind: NotificationKindEnum
    public var title: String
    public var subtitle: String
    public var targetScreen: String?
    public var targetParams: [String: String]
    public var createdAt: String

    public init(
        notificationId: String? = nil,
        userId: String? = nil,
        kind: NotificationKindEnum = .general,
        title: String = "",
        subtitle: String = "",
        targetScreen: String? = nil,
        targetParams: [String: String] = [:],
        createdAt: String = ""
    ) {
        self.notificationId = notificationId?.lowercased()
        self.userId = userId?.lowercased()
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.targetScreen = targetScreen
        self.targetParams = targetParams
        self.createdAt = createdAt
    }

    public var target: NotificationTarget {
        NotificationTarget(screen: targetScreen, params: targetParams) ?? kind.spec.defaultTarget
    }

    /// Conversación a la que pertenece, si la tiene.
    public var chatId: String? {
        guard case .chat(let chatId) = target else { return nil }
        return chatId
    }

    public func isFor(userId: String) -> Bool {
        guard let recipient = self.userId else { return true }
        return recipient.caseInsensitiveCompare(userId) == .orderedSame
    }
}

// MARK: - Lectura de userInfo

nonisolated extension PushMessage {
    private enum Key {
        static let id = "id"
        static let userId = "user_id"
        static let kind = "kind"
        static let title = "title"
        static let subtitle = "subtitle"
        static let screen = "target_screen"
        static let params = "target_params"
        static let createdAt = "created_at"
    }

    /// Nunca falla: lo que falte o no se entienda toma su valor por defecto.
    public init(userInfo: [AnyHashable: Any]) {
        func value(_ key: String) -> String? {
            guard let text = userInfo[key] as? String,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return text
        }

        let alert = (userInfo["aps"] as? [AnyHashable: Any])?["alert"]
        let alertFields = alert as? [AnyHashable: Any]

        self.init(
            notificationId: value(Key.id),
            userId: value(Key.userId),
            kind: value(Key.kind).flatMap(NotificationKindEnum.init(rawValue:)) ?? .general,
            title: value(Key.title) ?? alertFields?["title"] as? String ?? "",
            subtitle: value(Key.subtitle) ?? alertFields?["body"] as? String ?? alert as? String ?? "",
            targetScreen: value(Key.screen),
            targetParams: value(Key.params).map(Self.params(from:)) ?? [:],
            createdAt: value(Key.createdAt) ?? ""
        )
    }

    private static func params(from json: String) -> [String: String] {
        (try? JSONDecoder().decode([String: String].self, from: Data(json.utf8))) ?? [:]
    }
}

// MARK: - Conversión con la bandeja

nonisolated extension PushMessage {
    public init(_ notification: Notification) {
        self.init(
            notificationId: notification.id,
            userId: notification.userId,
            kind: notification.kind,
            title: notification.title,
            subtitle: notification.subtitle,
            targetScreen: notification.targetScreen,
            targetParams: notification.targetParams ?? [:],
            createdAt: notification.createdAt
        )
    }

    /// Fila de la bandeja, o nil si el aviso no existe en la base de datos.
    public var notification: Notification? {
        guard let notificationId, let userId else { return nil }
        return Notification(
            id: notificationId,
            userId: userId,
            kind: kind,
            title: title,
            subtitle: subtitle,
            targetScreen: targetScreen,
            targetParams: targetParams,
            createdAt: createdAt
        )
    }
}
