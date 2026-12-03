//
//  ListingSharedService.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de servicio compartido de publicación correspondiente a la tabla `listing_shared_services` en Supabase.
nonisolated public struct ListingSharedService: Codable, Identifiable, Hashable, Sendable {
    public var id: String?
    public var listingId: String
    public var name: String
    public var amount: Double

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case name
        case amount
    }

    public init(
        id: String? = nil,
        listingId: String = "",
        name: String = "",
        amount: Double = 0
    ) {
        self.id = id
        self.listingId = listingId
        self.name = name
        self.amount = amount
    }

    public func copy(
        id: String? = nil,
        listingId: String? = nil,
        name: String? = nil,
        amount: Double? = nil
    ) -> ListingSharedService {
        ListingSharedService(
            id: id ?? self.id,
            listingId: listingId ?? self.listingId,
            name: name ?? self.name,
            amount: amount ?? self.amount
        )
    }
}
