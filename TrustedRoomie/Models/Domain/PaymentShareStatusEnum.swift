//
//  PaymentShareStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum PaymentShareStatusEnum: String, Codable, CaseIterable, Sendable {
    case pendiente = "pendiente"
    case faltaTitular = "falta_titular"
    case faltaInquilino = "falta_inquilino"
    case validado = "validado"
}
