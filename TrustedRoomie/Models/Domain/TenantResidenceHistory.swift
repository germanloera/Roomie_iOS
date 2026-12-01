//
//  TenantResidenceHistory.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de historial de residencia del inquilino correspondiente a la tabla `tenant_residence_history` en Supabase.
nonisolated public struct TenantResidenceHistory: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var userId: String
    public var propertyName: String
    public var zone: String
    public var period: String
    public var exitReason: String?
    public var createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case propertyName = "property_name"
        case zone
        case period
        case exitReason = "exit_reason"
        case createdAt = "created_at"
    }

    public init(
        id: String = "",
        userId: String = "",
        propertyName: String = "",
        zone: String = "",
        period: String = "",
        exitReason: String? = nil,
        createdAt: String = ""
    ) {
        self.id = id
        self.userId = userId
        self.propertyName = propertyName
        self.zone = zone
        self.period = period
        self.exitReason = exitReason
        self.createdAt = createdAt
    }
}
