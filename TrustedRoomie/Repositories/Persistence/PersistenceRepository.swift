//
//  PersistenceRepository.swift
//  TrustedRoomie
//

import Foundation
import SwiftData

/// Implementación del repositorio de persistencia local `[key, valor]` respaldada por SwiftData.
nonisolated public final class PersistenceRepository: PersistenceRepositoryProtocol, @unchecked Sendable {
    public static let shared = PersistenceRepository()

    public let modelContainer: ModelContainer
    private let storeActor: PersistenceStoreActor

    public init(isStoredInMemoryOnly: Bool = false) {
        let schema = Schema([PersistenceEntry.self])
        let container: ModelContainer
        do {
            let configuration = ModelConfiguration(
                "TrustedRoomiePersistence",
                schema: schema,
                isStoredInMemoryOnly: isStoredInMemoryOnly
            )
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            Task { @MainActor in
                e("PersistenceRepository -> init disk container failed, falling back to in-memory", error: error)
            }
            let fallbackConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: true
            )
            do {
                container = try ModelContainer(for: schema, configurations: [fallbackConfiguration])
            } catch let fallbackError {
                fatalError("No se pudo inicializar ModelContainer de persistencia: \(fallbackError)")
            }
        }
        self.modelContainer = container
        self.storeActor = PersistenceStoreActor(modelContainer: container)
    }

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.storeActor = PersistenceStoreActor(modelContainer: modelContainer)
    }

    public func save<T: Codable & Sendable>(_ value: T, forKey key: String) async throws {
        let data: Data
        do {
            data = try JSONEncoder().encode(value)
        } catch {
            throw PersistenceError.encodingFailed(key: key, underlying: error)
        }

        do {
            try await storeActor.upsert(key: key, data: data)
        } catch {
            throw PersistenceError.storeOperationFailed(underlying: error)
        }
    }

    public func get<T: Codable & Sendable>(_ type: T.Type, forKey key: String) async throws -> T? {
        let data: Data?
        do {
            data = try await storeActor.fetchData(forKey: key)
        } catch {
            throw PersistenceError.storeOperationFailed(underlying: error)
        }

        guard let data else { return nil }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw PersistenceError.decodingFailed(key: key, underlying: error)
        }
    }

    public func exists(forKey key: String) async throws -> Bool {
        do {
            return try await storeActor.exists(forKey: key)
        } catch {
            throw PersistenceError.storeOperationFailed(underlying: error)
        }
    }

    public func remove(forKey key: String) async throws {
        do {
            try await storeActor.delete(forKey: key)
        } catch {
            throw PersistenceError.storeOperationFailed(underlying: error)
        }
    }

    public func clearAll() async throws {
        do {
            try await storeActor.deleteAll()
        } catch {
            throw PersistenceError.storeOperationFailed(underlying: error)
        }
    }

    public func allKeys() async throws -> [String] {
        do {
            return try await storeActor.allKeys()
        } catch {
            throw PersistenceError.storeOperationFailed(underlying: error)
        }
    }

    public func resolve<T: Codable & Sendable>(
        _ type: T.Type,
        forKey key: String,
        policy: PersistencePolicy,
        remoteFetch: @Sendable () async throws -> T
    ) async throws -> T {
        switch policy {
        case .remoteOnly(let saveLocally):
            let remoteValue = try await remoteFetch()
            if saveLocally {
                try await save(remoteValue, forKey: key)
            }
            return remoteValue

        case .cacheFirst(let saveOnRemoteFetch):
            // Si existe y decodifica correctamente, retornamos el dato guardado previamente;
            // si no existe (o falló decodificación por cambio de esquema), recargamos de BD.
            if let cached = try? await get(T.self, forKey: key) {
                return cached
            }
            let remoteValue = try await remoteFetch()
            if saveOnRemoteFetch {
                try await save(remoteValue, forKey: key)
            }
            return remoteValue

        case .cacheOnly:
            guard let cached = try await get(T.self, forKey: key) else {
                throw PersistenceError.notFound(key: key)
            }
            return cached
        }
    }
}
