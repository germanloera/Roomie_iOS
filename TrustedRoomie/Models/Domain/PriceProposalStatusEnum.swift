//
//  PriceProposalStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum PriceProposalStatusEnum: String, Codable, CaseIterable, Sendable {
    case enNegociacion = "en_negociacion"
    case aceptada = "aceptada"
    case cancelada = "cancelada"
}
