//
//  PropertySummary.swift
//  TrustedRoomie
//

import Foundation

/// Campos de `properties` que necesitan las tabs Roomies y Pagos. `zone` puede ser null en la base.
nonisolated public struct PropertySummary: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var zone: String?
    public var city: String
    /// El titular vive ahí y paga su parte de la renta.
    public var ownerLivesInProperty: Bool? = nil

    enum CodingKeys: String, CodingKey {
        case id, name, zone, city
        case ownerLivesInProperty = "owner_lives_in_property"
    }

    /// Zona de la propiedad, o la ciudad si no tiene.
    @MainActor
    public var location: String {
        zone.isBlank ? city : zone.orEmpty
    }
}
