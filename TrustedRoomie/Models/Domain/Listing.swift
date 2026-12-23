//
//  Listing.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation

/// Entidad de publicación correspondiente a la tabla `listings` en Supabase.
nonisolated public struct Listing: Codable, Identifiable, Hashable, Sendable {
    public var id: String?
    public var propertyId: String
    public var titularUserId: String
    public var title: String
    public var price: Double
    public var currency: String
    public var sizeDescription: String
    public var roomsCount: Int
    public var status: ListingStatusEnum
    public var mapX: Int?
    public var mapY: Int?
    public var hue: Int?
    public var coverPhotoUrl: String?
    public var createdAt: String?
    public var updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case titularUserId = "titular_user_id"
        case title
        case price
        case currency
        case sizeDescription = "size_description"
        case roomsCount = "rooms_count"
        case status
        case mapX = "map_x"
        case mapY = "map_y"
        case hue
        case coverPhotoUrl = "cover_photo_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String? = nil,
        propertyId: String = "",
        titularUserId: String = "",
        title: String = "",
        price: Double = 0,
        currency: String = "MXN",
        sizeDescription: String = "",
        roomsCount: Int = 3,
        status: ListingStatusEnum = .disponible,
        mapX: Int? = nil,
        mapY: Int? = nil,
        hue: Int? = 150,
        coverPhotoUrl: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) {
        self.id = id
        self.propertyId = propertyId
        self.titularUserId = titularUserId
        self.title = title
        self.price = price
        self.currency = currency
        self.sizeDescription = sizeDescription
        self.roomsCount = roomsCount
        self.status = status
        self.mapX = mapX
        self.mapY = mapY
        self.hue = hue
        self.coverPhotoUrl = coverPhotoUrl
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// `price`, `currency`, `size_description`, `rooms_count` y `status` admiten NULL en la tabla.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decodeIfPresent(String.self, forKey: .id)
        self.propertyId = try container.decode(String.self, forKey: .propertyId)
        self.titularUserId = try container.decode(String.self, forKey: .titularUserId)
        self.title = try container.decode(String.self, forKey: .title)
        self.price = try container.decodeIfPresent(Double.self, forKey: .price) ?? 0
        self.currency = try container.decodeIfPresent(String.self, forKey: .currency) ?? "MXN"
        self.sizeDescription = try container.decodeIfPresent(String.self, forKey: .sizeDescription) ?? ""
        self.roomsCount = try container.decodeIfPresent(Int.self, forKey: .roomsCount) ?? 3
        self.status = try container.decodeIfPresent(ListingStatusEnum.self, forKey: .status) ?? .disponible
        self.mapX = try container.decodeIfPresent(Int.self, forKey: .mapX)
        self.mapY = try container.decodeIfPresent(Int.self, forKey: .mapY)
        self.hue = try container.decodeIfPresent(Int.self, forKey: .hue)
        self.coverPhotoUrl = try container.decodeIfPresent(String.self, forKey: .coverPhotoUrl)
        self.createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        self.updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
    }

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        titularUserId: String? = nil,
        title: String? = nil,
        price: Double? = nil,
        currency: String? = nil,
        sizeDescription: String? = nil,
        roomsCount: Int? = nil,
        status: ListingStatusEnum? = nil,
        mapX: Int? = nil,
        mapY: Int? = nil,
        hue: Int? = nil,
        coverPhotoUrl: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> Listing {
        Listing(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            titularUserId: titularUserId ?? self.titularUserId,
            title: title ?? self.title,
            price: price ?? self.price,
            currency: currency ?? self.currency,
            sizeDescription: sizeDescription ?? self.sizeDescription,
            roomsCount: roomsCount ?? self.roomsCount,
            status: status ?? self.status,
            mapX: mapX ?? self.mapX,
            mapY: mapY ?? self.mapY,
            hue: hue ?? self.hue,
            coverPhotoUrl: coverPhotoUrl ?? self.coverPhotoUrl,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
