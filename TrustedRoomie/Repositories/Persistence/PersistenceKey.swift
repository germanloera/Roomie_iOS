//
//  PersistenceKey.swift
//  TrustedRoomie
//

import Foundation

/// Llave tipada para almacenar y recuperar valores `[key, valor]` de forma segura.
nonisolated public struct PersistenceKey<Value: Codable & Sendable>: Sendable, Hashable {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }
}

/// Catálogo de llaves estándar para entidades de base de datos, manteniendo libertad para llaves arbitrarias.
nonisolated public enum PersistenceKeys {
    public static var currentUser: PersistenceKey<User> {
        PersistenceKey("db.current_user")
    }

    public static func emergencyContacts(userId: String) -> PersistenceKey<[EmergencyContact]> {
        PersistenceKey("db.emergency_contacts.\(userId)")
    }

    public static func userHistory(userId: String) -> PersistenceKey<[TenantResidenceHistory]> {
        PersistenceKey("db.user_history.\(userId)")
    }

    public static func userReviews(userId: String) -> PersistenceKey<[Review]> {
        PersistenceKey("db.user_reviews.\(userId)")
    }
    
    public static var availableListings: PersistenceKey<[Listing]> {
        PersistenceKey("db.available_listings")
    }

    public static func property(id: String) -> PersistenceKey<Property> {
        PersistenceKey("db.property.\(id)")
    }

    public static func listing(id: String) -> PersistenceKey<Listing> {
        PersistenceKey("db.listing.\(id)")
    }
}
