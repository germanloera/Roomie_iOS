//
//  Notification.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de notificación correspondiente a la tabla `notifications` en Supabase.
nonisolated public struct Notification: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var userId: String
    public var kind: NotificationKindEnum
    public var title: String
    public var subtitle: String
    public var isRead: Bool
    public var targetScreen: String?
    public var targetParams: [String: String]?
    public var createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case kind
        case title
        case subtitle
        case isRead = "is_read"
        case targetScreen = "target_screen"
        case targetParams = "target_params"
        case createdAt = "created_at"
    }

    public init(
        id: String = "",
        userId: String = "",
        kind: NotificationKindEnum = .chat,
        title: String = "",
        subtitle: String = "",
        isRead: Bool = false,
        targetScreen: String? = nil,
        targetParams: [String: String]? = nil,
        createdAt: String = ""
    ) {
        self.id = id
        self.userId = userId
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.isRead = isRead
        self.targetScreen = targetScreen
        self.targetParams = targetParams
        self.createdAt = createdAt
    }

    public func copy(
        id: String? = nil,
        userId: String? = nil,
        kind: NotificationKindEnum? = nil,
        title: String? = nil,
        subtitle: String? = nil,
        isRead: Bool? = nil,
        targetScreen: String? = nil,
        targetParams: [String: String]? = nil,
        createdAt: String? = nil
    ) -> Notification {
        Notification(
            id: id ?? self.id,
            userId: userId ?? self.userId,
            kind: kind ?? self.kind,
            title: title ?? self.title,
            subtitle: subtitle ?? self.subtitle,
            isRead: isRead ?? self.isRead,
            targetScreen: targetScreen ?? self.targetScreen,
            targetParams: targetParams ?? self.targetParams,
            createdAt: createdAt ?? self.createdAt
        )
    }
}
