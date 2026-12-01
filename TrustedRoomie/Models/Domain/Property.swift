//
//  Property.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de propiedad correspondiente a la tabla `properties` en Supabase.
nonisolated public struct Property: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var titularUserId: String
    public var name: String
    public var exactAddress: String
    public var zone: String
    public var city: String
    public var countryCode: String
    public var latitude: Double?
    public var longitude: Double?
    public var ownerLivesInProperty: Bool
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case titularUserId = "titular_user_id"
        case name
        case exactAddress = "exact_address"
        case zone
        case city
        case countryCode = "country_code"
        case latitude
        case longitude
        case ownerLivesInProperty = "owner_lives_in_property"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        titularUserId: String = "",
        name: String = "",
        exactAddress: String = "",
        zone: String = "",
        city: String = "",
        countryCode: String = "mx",
        latitude: Double? = nil,
        longitude: Double? = nil,
        ownerLivesInProperty: Bool = true,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.titularUserId = titularUserId
        self.name = name
        self.exactAddress = exactAddress
        self.zone = zone
        self.city = city
        self.countryCode = countryCode
        self.latitude = latitude
        self.longitude = longitude
        self.ownerLivesInProperty = ownerLivesInProperty
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
