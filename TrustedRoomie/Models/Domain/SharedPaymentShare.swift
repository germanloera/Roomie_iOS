//
//  SharedPaymentShare.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de cuota de pago compartido correspondiente a la tabla `shared_payment_shares` en Supabase.
nonisolated public struct SharedPaymentShare: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var sharedPaymentId: String
    public var userId: String
    public var amount: Double
    public var tenantConfirmed: Bool
    public var titularConfirmed: Bool
    public var evidenceUrl: String?
    public var evidenceFileName: String?
    public var status: PaymentShareStatusEnum
    public var tenantReportedAt: String?
    public var titularConfirmedAt: String?
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case sharedPaymentId = "shared_payment_id"
        case userId = "user_id"
        case amount
        case tenantConfirmed = "tenant_confirmed"
        case titularConfirmed = "titular_confirmed"
        case evidenceUrl = "evidence_url"
        case evidenceFileName = "evidence_file_name"
        case status
        case tenantReportedAt = "tenant_reported_at"
        case titularConfirmedAt = "titular_confirmed_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        sharedPaymentId: String = "",
        userId: String = "",
        amount: Double = 0,
        tenantConfirmed: Bool = false,
        titularConfirmed: Bool = false,
        evidenceUrl: String? = nil,
        evidenceFileName: String? = nil,
        status: PaymentShareStatusEnum = .pendiente,
        tenantReportedAt: String? = nil,
        titularConfirmedAt: String? = nil,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.sharedPaymentId = sharedPaymentId
        self.userId = userId
        self.amount = amount
        self.tenantConfirmed = tenantConfirmed
        self.titularConfirmed = titularConfirmed
        self.evidenceUrl = evidenceUrl
        self.evidenceFileName = evidenceFileName
        self.status = status
        self.tenantReportedAt = tenantReportedAt
        self.titularConfirmedAt = titularConfirmedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
