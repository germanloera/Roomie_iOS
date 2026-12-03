//
//  ListingAmenity.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de amenidad de publicación correspondiente a la tabla `listing_amenities` en Supabase.
nonisolated public struct ListingAmenity: Codable, Identifiable, Hashable, Sendable {
    public var id: String?
    public var listingId: String
    public var name: String

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case name
    }

    public init(
        id: String? = nil,
        listingId: String = "",
        name: String = ""
    ) {
        self.id = id
        self.listingId = listingId
        self.name = name
    }

    public func copy(
        id: String? = nil,
        listingId: String? = nil,
        name: String? = nil
    ) -> ListingAmenity {
        ListingAmenity(
            id: id ?? self.id,
            listingId: listingId ?? self.listingId,
            name: name ?? self.name
        )
    }
}
