//
//  IncidentPaymentModeEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum IncidentPaymentModeEnum: String, Codable, CaseIterable, Sendable {
    case ninguno = "ninguno"
    case unico = "unico"
    case recurrente = "recurrente"
}
