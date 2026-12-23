//
//  NewHouseOccupant.swift
//  TrustedRoomie
//

import Foundation

/// Datos para insertar en `house_occupants`. La base genera id, estado (`activo`) y fechas.
nonisolated public struct NewHouseOccupant: Encodable, Hashable, Sendable {
    public let propertyId: String
    public let userId: String
    public let role: OccupantRoleEnum

    enum CodingKeys: String, CodingKey {
        case propertyId = "property_id"
        case userId = "user_id"
        case role
    }

    public init(propertyId: String, userId: String, role: OccupantRoleEnum) {
        self.propertyId = propertyId
        self.userId = userId
        self.role = role
    }
}
