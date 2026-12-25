//
//  Property.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation


/// Entidad de propiedad correspondiente a la tabla `properties` en Supabase.
nonisolated public struct Property: Codable, Identifiable, Hashable, Sendable {
    public var id: String?
    public var titularUserId: String
    public var name: String
    public var exactAddress: String
    public var address2: String
    public var zone: String
    public var city: String
    public var state: String
    public var zip: String
    public var countryCode: String
    public var latitude: Double?
    public var longitude: Double?
    public var ownerLivesInProperty: Bool
    public var createdAt: String?
    public var updatedAt: String?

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
        case address2
        case state
        case zip
    }

    public init(
        id: String? = nil,
        titularUserId: String = "",
        name: String = "",
        exactAddress: String = "",
        zone: String = "",
        city: String = "",
        countryCode: String = "mx",
        latitude: Double? = nil,
        longitude: Double? = nil,
        ownerLivesInProperty: Bool = true,
        createdAt: String? = nil,
        updatedAt: String? = nil,
        address2: String = "",
        state: String = "",
        zip: String = ""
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
        self.state = state
        self.address2 = address2
        self.zip = zip
    }

    /// `address2`, `zone`, `state` y `zip` admiten NULL en la tabla, y Android no las llena todas.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decodeIfPresent(String.self, forKey: .id),
            titularUserId: try container.decode(String.self, forKey: .titularUserId),
            name: try container.decode(String.self, forKey: .name),
            exactAddress: try container.decodeIfPresent(String.self, forKey: .exactAddress) ?? "",
            zone: try container.decodeIfPresent(String.self, forKey: .zone) ?? "",
            city: try container.decodeIfPresent(String.self, forKey: .city) ?? "",
            countryCode: try container.decodeIfPresent(String.self, forKey: .countryCode) ?? "MX",
            latitude: try container.decodeIfPresent(Double.self, forKey: .latitude),
            longitude: try container.decodeIfPresent(Double.self, forKey: .longitude),
            ownerLivesInProperty: try container.decodeIfPresent(Bool.self, forKey: .ownerLivesInProperty) ?? true,
            createdAt: try container.decodeIfPresent(String.self, forKey: .createdAt),
            updatedAt: try container.decodeIfPresent(String.self, forKey: .updatedAt),
            address2: try container.decodeIfPresent(String.self, forKey: .address2) ?? "",
            state: try container.decodeIfPresent(String.self, forKey: .state) ?? "",
            zip: try container.decodeIfPresent(String.self, forKey: .zip) ?? ""
        )
    }

    public func copy(
        id: String? = nil,
        titularUserId: String? = nil,
        name: String? = nil,
        exactAddress: String? = nil,
        zone: String? = nil,
        city: String? = nil,
        countryCode: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        ownerLivesInProperty: Bool? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil,
        address2: String? = nil,
        state: String? = nil,
        zip: String? = nil
    ) -> Property {
        Property(
            id: id ?? self.id,
            titularUserId: titularUserId ?? self.titularUserId,
            name: name ?? self.name,
            exactAddress: exactAddress ?? self.exactAddress,
            zone: zone ?? self.zone,
            city: city ?? self.city,
            countryCode: countryCode ?? self.countryCode,
            latitude: latitude ?? self.latitude,
            longitude: longitude ?? self.longitude,
            ownerLivesInProperty: ownerLivesInProperty ?? self.ownerLivesInProperty,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt,
            address2: address2 ?? self.address2,
            state: state ?? self.state,
            zip: zip ?? self.zip
        )
    }
}


