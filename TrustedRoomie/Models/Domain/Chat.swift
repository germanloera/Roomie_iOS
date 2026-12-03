//
//  Chat.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de chat correspondiente a la tabla `chats` en Supabase.
nonisolated public struct Chat: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String?
    public var listingId: String?
    public var isGroup: Bool
    public var name: String?
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case listingId = "listing_id"
        case isGroup = "is_group"
        case name
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        propertyId: String? = nil,
        listingId: String? = nil,
        isGroup: Bool = false,
        name: String? = nil,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.propertyId = propertyId
        self.listingId = listingId
        self.isGroup = isGroup
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        listingId: String? = nil,
        isGroup: Bool? = nil,
        name: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> Chat {
        Chat(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            listingId: listingId ?? self.listingId,
            isGroup: isGroup ?? self.isGroup,
            name: name ?? self.name,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
