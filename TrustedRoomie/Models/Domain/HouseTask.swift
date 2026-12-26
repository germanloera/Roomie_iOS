//
//  HouseTask.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de tarea del hogar correspondiente a la tabla `tasks` en Supabase.
nonisolated public struct HouseTask: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var title: String
    public var assignedToUserId: String
    public var done: Bool
    public var doneAt: String?
    public var createdAt: String
    public var updatedAt: String
    /// Usuario asignado, embebido con `users:user_profiles!assigned_to_user_id(name, nickname)`. Solo trae los campos solicitados.
    public var users: User?

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case title
        case assignedToUserId = "assigned_to_user_id"
        case done
        case doneAt = "done_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case users
    }

    public init(
        id: String = "",
        propertyId: String = "",
        title: String = "",
        assignedToUserId: String = "",
        done: Bool = false,
        doneAt: String? = nil,
        createdAt: String = "",
        updatedAt: String = "",
        users: User? = nil
    ) {
        self.id = id
        self.propertyId = propertyId
        self.title = title
        self.assignedToUserId = assignedToUserId
        self.done = done
        self.doneAt = doneAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.users = users
    }

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        title: String? = nil,
        assignedToUserId: String? = nil,
        done: Bool? = nil,
        doneAt: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil,
        users: User? = nil
    ) -> HouseTask {
        HouseTask(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            title: title ?? self.title,
            assignedToUserId: assignedToUserId ?? self.assignedToUserId,
            done: done ?? self.done,
            doneAt: doneAt ?? self.doneAt,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt,
            users: users ?? self.users
        )
    }
}
