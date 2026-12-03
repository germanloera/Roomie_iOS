//
//  ListingNearbyPlace.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de lugar cercano de publicación correspondiente a la tabla `listing_nearby_places` en Supabase.
nonisolated public struct ListingNearbyPlace: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var listingId: String
    public var placeDescription: String

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case placeDescription = "place_description"
    }

    public init(
        id: String = "",
        listingId: String = "",
        placeDescription: String = ""
    ) {
        self.id = id
        self.listingId = listingId
        self.placeDescription = placeDescription
    }

    public func copy(
        id: String? = nil,
        listingId: String? = nil,
        placeDescription: String? = nil
    ) -> ListingNearbyPlace {
        ListingNearbyPlace(
            id: id ?? self.id,
            listingId: listingId ?? self.listingId,
            placeDescription: placeDescription ?? self.placeDescription
        )
    }
}
