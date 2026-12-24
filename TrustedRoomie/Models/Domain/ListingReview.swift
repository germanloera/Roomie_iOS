//
//  ListingReview.swift
//  TrustedRoomie
//

import Foundation

/// Reseña del titular o del lugar con los datos de su autor, para el detalle de un anuncio.
nonisolated public struct ListingReview: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var targetType: ReviewTargetTypeEnum
    public var stars: Int
    public var comment: String
    public var author: OccupantUser?

    enum CodingKeys: String, CodingKey {
        case id
        case targetType = "target_type"
        case stars
        case comment
        case author = "users"
    }

    public init(
        id: String,
        targetType: ReviewTargetTypeEnum = .titular,
        stars: Int,
        comment: String = "",
        author: OccupantUser? = nil
    ) {
        self.id = id
        self.targetType = targetType
        self.stars = stars
        self.comment = comment
        self.author = author
    }
}
