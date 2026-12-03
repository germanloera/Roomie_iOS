//
//  ListingPhoto.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de foto de publicación correspondiente a la tabla `listing_photos` en Supabase.
nonisolated public struct ListingPhoto: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var listingId: String
    public var photoUrl: String
    public var displayOrder: Int
    public var isCover: Bool
    public var createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case photoUrl = "photo_url"
        case displayOrder = "display_order"
        case isCover = "is_cover"
        case createdAt = "created_at"
    }

    public init(
        id: String = "",
        listingId: String = "",
        photoUrl: String = "",
        displayOrder: Int = 1,
        isCover: Bool = false,
        createdAt: String = ""
    ) {
        self.id = id
        self.listingId = listingId
        self.photoUrl = photoUrl
        self.displayOrder = displayOrder
        self.isCover = isCover
        self.createdAt = createdAt
    }

    public func copy(
        id: String? = nil,
        listingId: String? = nil,
        photoUrl: String? = nil,
        displayOrder: Int? = nil,
        isCover: Bool? = nil,
        createdAt: String? = nil
    ) -> ListingPhoto {
        ListingPhoto(
            id: id ?? self.id,
            listingId: listingId ?? self.listingId,
            photoUrl: photoUrl ?? self.photoUrl,
            displayOrder: displayOrder ?? self.displayOrder,
            isCover: isCover ?? self.isCover,
            createdAt: createdAt ?? self.createdAt
        )
    }
}
