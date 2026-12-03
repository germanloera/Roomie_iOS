//
//  PriceChangeProposal.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de propuesta de cambio de precio correspondiente a la tabla `price_change_proposals` en Supabase.
nonisolated public struct PriceChangeProposal: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var sharedPaymentId: String
    public var proposedByUserId: String
    public var currentTotal: Double
    public var proposedTotal: Double
    public var roundNumber: Int
    public var comment: String?
    public var evidenceUrl: String?
    public var status: PriceProposalStatusEnum
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case sharedPaymentId = "shared_payment_id"
        case proposedByUserId = "proposed_by_user_id"
        case currentTotal = "current_total"
        case proposedTotal = "proposed_total"
        case roundNumber = "round_number"
        case comment
        case evidenceUrl = "evidence_url"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        sharedPaymentId: String = "",
        proposedByUserId: String = "",
        currentTotal: Double = 0,
        proposedTotal: Double = 0,
        roundNumber: Int = 1,
        comment: String? = nil,
        evidenceUrl: String? = nil,
        status: PriceProposalStatusEnum = .enNegociacion,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.sharedPaymentId = sharedPaymentId
        self.proposedByUserId = proposedByUserId
        self.currentTotal = currentTotal
        self.proposedTotal = proposedTotal
        self.roundNumber = roundNumber
        self.comment = comment
        self.evidenceUrl = evidenceUrl
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public func copy(
        id: String? = nil,
        sharedPaymentId: String? = nil,
        proposedByUserId: String? = nil,
        currentTotal: Double? = nil,
        proposedTotal: Double? = nil,
        roundNumber: Int? = nil,
        comment: String? = nil,
        evidenceUrl: String? = nil,
        status: PriceProposalStatusEnum? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> PriceChangeProposal {
        PriceChangeProposal(
            id: id ?? self.id,
            sharedPaymentId: sharedPaymentId ?? self.sharedPaymentId,
            proposedByUserId: proposedByUserId ?? self.proposedByUserId,
            currentTotal: currentTotal ?? self.currentTotal,
            proposedTotal: proposedTotal ?? self.proposedTotal,
            roundNumber: roundNumber ?? self.roundNumber,
            comment: comment ?? self.comment,
            evidenceUrl: evidenceUrl ?? self.evidenceUrl,
            status: status ?? self.status,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
