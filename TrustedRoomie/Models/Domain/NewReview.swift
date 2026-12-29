//
//  NewReview.swift
//  TrustedRoomie
//

import Foundation

/// Datos para insertar en `reviews` una reseña. La base genera id y fecha.
nonisolated public struct NewReview: Encodable, Hashable, Sendable {
    public let propertyId: String
    public let authorUserId: String
    public let targetType: ReviewTargetTypeEnum
    public let targetUserId: String?
    public let stars: Int
    public let comment: String

    enum CodingKeys: String, CodingKey {
        case propertyId = "property_id"
        case authorUserId = "author_user_id"
        case targetType = "target_type"
        case targetUserId = "target_user_id"
        case stars
        case comment
    }

    public init(target: ReviewTarget, authorUserId: String, stars: Int, comment: String) {
        self.propertyId = target.propertyId
        self.authorUserId = authorUserId
        self.targetType = target.type
        self.targetUserId = target.userId
        self.stars = stars
        self.comment = comment
    }
}
