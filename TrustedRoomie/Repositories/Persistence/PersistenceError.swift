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
            return "No existe un valor guardado para la llave '\(key)'."
        case .encodingFailed(let key, let underlying):
            return "No se pudo serializar el valor para la llave '\(key)': \(underlying.localizedDescription)"
        case .decodingFailed(let key, let underlying):
            return "No se pudo deserializar el valor para la llave '\(key)': \(underlying.localizedDescription)"
        case .storeOperationFailed(let underlying):
            return "Error en la operación de almacenamiento local: \(underlying.localizedDescription)"
        }
    }
}
