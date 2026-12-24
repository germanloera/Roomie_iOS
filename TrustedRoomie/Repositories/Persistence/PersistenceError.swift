//
//  PersistenceError.swift
//  TrustedRoomie
//

import Foundation

/// Errores del repositorio de persistencia local clave-valor.
nonisolated public enum PersistenceError: Error, LocalizedError, Sendable {
    case notFound(key: String)
    case encodingFailed(key: String, underlying: any Error)
    case decodingFailed(key: String, underlying: any Error)
    case storeOperationFailed(underlying: any Error)

    public var errorDescription: String? {
        switch self {
        case .notFound(let key):
            return String(localized: "error.persistence.not_found \(key)")
        case .encodingFailed(let key, let underlying):
            return String(localized: "error.persistence.encoding \(key) \(underlying.localizedDescription)")
        case .decodingFailed(let key, let underlying):
            return String(localized: "error.persistence.decoding \(key) \(underlying.localizedDescription)")
        case .storeOperationFailed(let underlying):
            return String(localized: "error.persistence.store \(underlying.localizedDescription)")
        }
    }
}
