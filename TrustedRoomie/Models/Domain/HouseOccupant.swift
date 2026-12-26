//
//  HouseOccupant.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Datos del usuario embebidos en las consultas de ocupantes: `users:user_profiles!user_id(name, nickname)`.
nonisolated public struct OccupantUser: Codable, Hashable, Sendable {
    public var name: String
    public var nickname: String?

    public init(name: String = "", nickname: String? = nil) {
        self.name = name
        self.nickname = nickname
    }

    /// Apodo del usuario, o su nombre si no tiene.
    @MainActor
    public var displayName: String {
        nickname.isBlank ? name : nickname.orEmpty
    }
}

/// Entidad de ocupante de la casa correspondiente a la tabla `house_occupants` en Supabase.
nonisolated public struct HouseOccupant: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var userId: String
    public var role: OccupantRoleEnum
    public var status: OccupantStatusEnum
    public var joinedAt: String
    public var exitDate: String?
    public var exitReason: String?
    public var createdAt: String
    public var updatedAt: String
    /// Solo presente cuando la consulta embebe al usuario.
    public var user: OccupantUser?

    /// Apodo del ocupante, o su nombre si no tiene.
    @MainActor
    public var displayName: String {
        user?.displayName ?? ""
    }

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case userId = "user_id"
        case role
        case status
        case joinedAt = "joined_at"
        case exitDate = "exit_date"
        case exitReason = "exit_reason"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case user = "users"
    }

    public init(
        id: String = "",
        propertyId: String = "",
        userId: String = "",
        role: OccupantRoleEnum = .tenant,
        status: OccupantStatusEnum = .activo,
        joinedAt: String = "",
        exitDate: String? = nil,
        exitReason: String? = nil,
        createdAt: String = "",
        updatedAt: String = "",
        user: OccupantUser? = nil
    ) {
        self.id = id
        self.propertyId = propertyId
        self.userId = userId
        self.role = role
        self.status = status
        self.joinedAt = joinedAt
        self.exitDate = exitDate
        self.exitReason = exitReason
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.user = user
    }

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        userId: String? = nil,
        role: OccupantRoleEnum? = nil,
        status: OccupantStatusEnum? = nil,
        joinedAt: String? = nil,
        exitDate: String? = nil,
        exitReason: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil,
        user: OccupantUser? = nil
    ) -> HouseOccupant {
        HouseOccupant(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            userId: userId ?? self.userId,
            role: role ?? self.role,
            status: status ?? self.status,
            joinedAt: joinedAt ?? self.joinedAt,
            exitDate: exitDate ?? self.exitDate,
            exitReason: exitReason ?? self.exitReason,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt,
            user: user ?? self.user
        )
    }
}
