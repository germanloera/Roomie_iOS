//
//  Event.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de evento correspondiente a la tabla `events` en Supabase.
nonisolated public struct Event: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var createdByUserId: String
    public var title: String
    public var eventDate: String
    public var eventTime: String
    public var isCompleted: Bool
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case createdByUserId = "created_by_user_id"
        case title
        case eventDate = "event_date"
        case eventTime = "event_time"
        case isCompleted = "is_completed"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        propertyId: String = "",
        createdByUserId: String = "",
        title: String = "",
        eventDate: String = "",
        eventTime: String = "",
        isCompleted: Bool = false,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.propertyId = propertyId
        self.createdByUserId = createdByUserId
        self.title = title
        self.eventDate = eventDate
        self.eventTime = eventTime
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        createdByUserId: String? = nil,
        title: String? = nil,
        eventDate: String? = nil,
        eventTime: String? = nil,
        isCompleted: Bool? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> Event {
        Event(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            createdByUserId: createdByUserId ?? self.createdByUserId,
            title: title ?? self.title,
            eventDate: eventDate ?? self.eventDate,
            eventTime: eventTime ?? self.eventTime,
            isCompleted: isCompleted ?? self.isCompleted,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
