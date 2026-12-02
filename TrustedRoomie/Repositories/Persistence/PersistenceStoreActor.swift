//
//  PersistenceStoreActor.swift
//  TrustedRoomie
//

import Foundation
import SwiftData

/// Actor dedicado de SwiftData que serializa operaciones clave-valor sobre `ModelContext`.
@ModelActor
public actor PersistenceStoreActor {
    public func upsert(key: String, data: Data) throws {
        let descriptor = FetchDescriptor<PersistenceEntry>(
            predicate: #Predicate<PersistenceEntry> { $0.key == key }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.value = data
            existing.updatedAt = Date()
        } else {
            let entry = PersistenceEntry(key: key, value: data)
            modelContext.insert(entry)
        }
        try modelContext.save()
    }

    public func fetchData(forKey key: String) throws -> Data? {
        var descriptor = FetchDescriptor<PersistenceEntry>(
            predicate: #Predicate<PersistenceEntry> { $0.key == key }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.value
    }

    public func exists(forKey key: String) throws -> Bool {
        let descriptor = FetchDescriptor<PersistenceEntry>(
            predicate: #Predicate<PersistenceEntry> { $0.key == key }
        )
        return try modelContext.fetchCount(descriptor) > 0
    }

    public func delete(forKey key: String) throws {
        try modelContext.delete(
            model: PersistenceEntry.self,
            where: #Predicate<PersistenceEntry> { $0.key == key }
        )
        try modelContext.save()
    }

    public func deleteAll() throws {
        try modelContext.delete(model: PersistenceEntry.self)
        try modelContext.save()
    }

    public func allKeys() throws -> [String] {
        let descriptor = FetchDescriptor<PersistenceEntry>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map(\.key)
    }
}
