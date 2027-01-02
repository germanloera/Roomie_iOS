//
//  HouseContact.swift
//  TrustedRoomie
//

import Foundation

/// Números que comparte una persona de la casa. Fila de `get_house_contacts`.
nonisolated public struct HouseContact: Hashable, Sendable {
    public var userId: String
    public var phone: String?
    public var emergencyContacts: [EmergencyContact] = []
}

nonisolated extension HouseContact: Decodable {
    private enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case phone
        case emergencyContacts = "emergency_contacts"
    }

    /// El servidor no envía el id de los contactos, que `EmergencyContact` exige.
    private struct Row: Decodable {
        let name: String
        let relation: String
        let phone: String
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        userId = try container.decode(String.self, forKey: .userId)
        phone = try container.decodeIfPresent(String.self, forKey: .phone)
        emergencyContacts = try container.decode([Row].self, forKey: .emergencyContacts)
            .map { EmergencyContact(name: $0.name, relation: $0.relation, phone: $0.phone) }
    }
}
