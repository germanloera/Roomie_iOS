//
//  PersistenceEntry.swift
//  TrustedRoomie
//

import Foundation
import SwiftData

/// Modelo SwiftData clave-valor `[key, Data]` para persistencia general de la aplicación.
@Model
nonisolated public final class PersistenceEntry {
    @Attribute(.unique) public var key: String
    public var value: Data
    public var updatedAt: Date

    public init(key: String, value: Data, updatedAt: Date = Date()) {
        self.key = key
        self.value = value
        self.updatedAt = updatedAt
    }
}
