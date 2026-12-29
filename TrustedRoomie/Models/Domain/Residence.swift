//
//  Residence.swift
//  TrustedRoomie
//

import Foundation

/// A quién o qué se reseña. En `lugar` no hay usuario.
nonisolated public struct ReviewTarget: Hashable, Sendable {
    public let propertyId: String
    public let type: ReviewTargetTypeEnum
    public let userId: String?
    public let name: String
}

/// Casa donde el usuario vive o vivió como inquilino, con su titular. La devuelve `get_my_residences`.
nonisolated public struct Residence: Decodable, Hashable, Sendable {
    public let propertyId: String
    public let joinedAt: String
    public let exitDate: String?
    public let name: String
    public let titularUserId: String
    public let titularName: String

    enum CodingKeys: String, CodingKey {
        case propertyId = "property_id"
        case joinedAt = "joined_at"
        case exitDate = "exit_date"
        case name
        case titularUserId = "titular_user_id"
        case titularName = "titular_name"
    }

    public var placeTarget: ReviewTarget {
        ReviewTarget(propertyId: propertyId, type: .lugar, userId: nil, name: name)
    }

    public var titularTarget: ReviewTarget {
        ReviewTarget(propertyId: propertyId, type: .titular, userId: titularUserId, name: titularName)
    }
}
