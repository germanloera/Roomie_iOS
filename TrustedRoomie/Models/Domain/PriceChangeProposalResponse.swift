//
//  PriceChangeProposalResponse.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de respuesta a propuesta de cambio de precio correspondiente a la tabla `price_change_proposal_responses` en Supabase.
nonisolated public struct PriceChangeProposalResponse: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var proposalId: String
    public var userId: String
    public var action: PriceResponseActionEnum
    public var note: String?
    public var respondedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case proposalId = "proposal_id"
        case userId = "user_id"
        case action
        case note
        case respondedAt = "responded_at"
    }

    public init(
        id: String = "",
        proposalId: String = "",
        userId: String = "",
        action: PriceResponseActionEnum = .aceptado,
        note: String? = nil,
        respondedAt: String = ""
    ) {
        self.id = id
        self.proposalId = proposalId
        self.userId = userId
        self.action = action
        self.note = note
        self.respondedAt = respondedAt
    }

    public func copy(
        id: String? = nil,
        proposalId: String? = nil,
        userId: String? = nil,
        action: PriceResponseActionEnum? = nil,
        note: String? = nil,
        respondedAt: String? = nil
    ) -> PriceChangeProposalResponse {
        PriceChangeProposalResponse(
            id: id ?? self.id,
            proposalId: proposalId ?? self.proposalId,
            userId: userId ?? self.userId,
            action: action ?? self.action,
            note: note ?? self.note,
            respondedAt: respondedAt ?? self.respondedAt
        )
    }
}
