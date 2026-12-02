//
//  PersistenceRepositoryProtocol.swift
//  TrustedRoomie
//

import Foundation

/// Contrato para el repositorio de persistencia local `[key, valor]`.
nonisolated public protocol PersistenceRepositoryProtocol: Sendable {
    /// Guarda cualquier valor `Codable & Sendable` bajo la llave especificada.
    func save<T: Codable & Sendable>(_ value: T, forKey key: String) async throws

    /// Recupera el valor guardado previamente para `key`, o `nil` si no existe.
    func get<T: Codable & Sendable>(_ type: T.Type, forKey key: String) async throws -> T?

    /// Verifica si existe un registro guardado para `key`.
    func exists(forKey key: String) async throws -> Bool

    /// Elimina el registro asociado a `key`.
    func remove(forKey key: String) async throws

    /// Limpia absolutamente todos los datos almacenados en persistencia local.
    func clearAll() async throws

    /// Retorna todas las llaves actualmente persistidas.
    func allKeys() async throws -> [String]

    /// Obtiene el dato según la política indicada (`remoteOnly`, `cacheFirst`, `cacheOnly`).
    /// - Si se usa `cacheFirst` y el dato no existe localmente, recarga desde `remoteFetch`
    ///   y decide con `saveOnRemoteFetch` si guardarlo.
    /// - Si se usa `remoteOnly`, consulta `remoteFetch` y decide con `saveLocally` si guardarlo.
    func resolve<T: Codable & Sendable>(
        _ type: T.Type,
        forKey key: String,
        policy: PersistencePolicy,
        remoteFetch: @Sendable () async throws -> T
    ) async throws -> T
}

public extension PersistenceRepositoryProtocol {
    /// Recupera un valor infiriendo el tipo esperado desde el contexto de llamada.
    nonisolated func get<T: Codable & Sendable>(forKey key: String) async throws -> T? {
        try await get(T.self, forKey: key)
    }

    /// Guarda un valor utilizando una llave tipada `PersistenceKey`.
    nonisolated func save<T: Codable & Sendable>(_ value: T, forKey key: PersistenceKey<T>) async throws {
        try await save(value, forKey: key.rawValue)
    }

    /// Recupera un valor utilizando una llave tipada `PersistenceKey`.
    nonisolated func get<T: Codable & Sendable>(forKey key: PersistenceKey<T>) async throws -> T? {
        try await get(T.self, forKey: key.rawValue)
    }

    /// Elimina un valor utilizando una llave tipada `PersistenceKey`.
    nonisolated func remove<T: Codable & Sendable>(forKey key: PersistenceKey<T>) async throws {
        try await remove(forKey: key.rawValue)
    }

    /// Verifica existencia utilizando una llave tipada `PersistenceKey`.
    nonisolated func exists<T: Codable & Sendable>(forKey key: PersistenceKey<T>) async throws -> Bool {
        try await exists(forKey: key.rawValue)
    }

    /// Resuelve un recurso con una llave tipada `PersistenceKey`.
    nonisolated func resolve<T: Codable & Sendable>(
        forKey key: PersistenceKey<T>,
        policy: PersistencePolicy = .cacheFirst(),
        remoteFetch: @Sendable () async throws -> T
    ) async throws -> T {
        try await resolve(T.self, forKey: key.rawValue, policy: policy, remoteFetch: remoteFetch)
    }
}
