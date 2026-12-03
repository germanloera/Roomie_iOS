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

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        tenantUserId: String? = nil,
        initiatedBy: ExitInitiatorEnum? = nil,
        reason: String? = nil,
        proposedDate: String? = nil,
        tenantAccepted: Bool? = nil,
        titularAccepted: Bool? = nil,
        status: ExitRequestStatusEnum? = nil,
        confirmedAt: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> ExitRequest {
        ExitRequest(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            tenantUserId: tenantUserId ?? self.tenantUserId,
            initiatedBy: initiatedBy ?? self.initiatedBy,
            reason: reason ?? self.reason,
            proposedDate: proposedDate ?? self.proposedDate,
            tenantAccepted: tenantAccepted ?? self.tenantAccepted,
            titularAccepted: titularAccepted ?? self.titularAccepted,
            status: status ?? self.status,
            confirmedAt: confirmedAt ?? self.confirmedAt,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
