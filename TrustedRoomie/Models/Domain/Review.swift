//
//  Review.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de reseña correspondiente a la tabla `reviews` en Supabase.
nonisolated public struct Review: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var authorUserId: String
    public var targetType: ReviewTargetTypeEnum
    public var targetUserId: String?
    public var stars: Int
    public var comment: String
    public var createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case authorUserId = "author_user_id"
        case targetType = "target_type"
        case targetUserId = "target_user_id"
        case stars
        case comment
        case createdAt = "created_at"
    }

    public init(
        id: String = "",
        propertyId: String = "",
        authorUserId: String = "",
        targetType: ReviewTargetTypeEnum = .titular,
        targetUserId: String? = nil,
        stars: Int = 0,
        comment: String = "",
        createdAt: String = ""
    ) {
        self.id = id
        self.propertyId = propertyId
        self.authorUserId = authorUserId
        self.targetType = targetType
        self.targetUserId = targetUserId
        self.stars = stars
        self.comment = comment
        self.createdAt = createdAt
    }
}
