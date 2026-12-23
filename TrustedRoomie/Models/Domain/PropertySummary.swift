//
//  PropertySummary.swift
//  TrustedRoomie
//

import Foundation

/// Campos de `properties` que necesita la tab Roomies. `zone` puede ser null en la base.
nonisolated public struct PropertySummary: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var zone: String?
    public var city: String

    /// Zona de la propiedad, o la ciudad si no tiene.
    @MainActor
    public var location: String {
        zone.isBlank ? city : zone.orEmpty
    }
}
