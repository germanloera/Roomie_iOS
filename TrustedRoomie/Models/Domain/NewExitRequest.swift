//
//  NewExitRequest.swift
//  TrustedRoomie
//

import Foundation

/// Datos para insertar en `exit_requests`. La base genera id, estado (`pendiente`) y fechas;
/// `proposed_date` queda vacío porque la fecha la define el titular.
nonisolated public struct NewExitRequest: Encodable, Hashable, Sendable {
    public let propertyId: String
    public let tenantUserId: String
    public let initiatedBy: ExitInitiatorEnum
    public let reason: String
    public let tenantAccepted: Bool
    public let titularAccepted: Bool

    enum CodingKeys: String, CodingKey {
        case propertyId = "property_id"
        case tenantUserId = "tenant_user_id"
        case initiatedBy = "initiated_by"
        case reason
        case tenantAccepted = "tenant_accepted"
        case titularAccepted = "titular_accepted"
    }

    /// Quien inicia la solicitud queda como aceptado.
    public init(propertyId: String, tenantUserId: String, initiatedBy: ExitInitiatorEnum, reason: String) {
        self.propertyId = propertyId
        self.tenantUserId = tenantUserId
        self.initiatedBy = initiatedBy
        self.reason = reason
        self.tenantAccepted = initiatedBy == .inquilino
        self.titularAccepted = initiatedBy == .titular
    }
}
