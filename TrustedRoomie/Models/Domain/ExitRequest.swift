//
//  ExitRequest.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de solicitud de salida correspondiente a la tabla `exit_requests` en Supabase.
nonisolated public struct ExitRequest: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var tenantUserId: String
    public var initiatedBy: ExitInitiatorEnum
    public var reason: String
    public var proposedDate: String?
    public var tenantAccepted: Bool
    public var titularAccepted: Bool
    public var status: ExitRequestStatusEnum
    public var confirmedAt: String?
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case tenantUserId = "tenant_user_id"
        case initiatedBy = "initiated_by"
        case reason
        case proposedDate = "proposed_date"
        case tenantAccepted = "tenant_accepted"
        case titularAccepted = "titular_accepted"
        case status
        case confirmedAt = "confirmed_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        propertyId: String = "",
        tenantUserId: String = "",
        initiatedBy: ExitInitiatorEnum = .inquilino,
        reason: String = "",
        proposedDate: String? = nil,
        tenantAccepted: Bool = false,
        titularAccepted: Bool = false,
        status: ExitRequestStatusEnum = .pendiente,
        confirmedAt: String? = nil,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.propertyId = propertyId
        self.tenantUserId = tenantUserId
        self.initiatedBy = initiatedBy
        self.reason = reason
        self.proposedDate = proposedDate
        self.tenantAccepted = tenantAccepted
        self.titularAccepted = titularAccepted
        self.status = status
        self.confirmedAt = confirmedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
