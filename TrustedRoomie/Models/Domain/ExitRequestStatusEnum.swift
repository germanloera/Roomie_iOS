//
//  ExitRequestStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum ExitRequestStatusEnum: String, Codable, CaseIterable, Sendable {
    case pendiente = "pendiente"
    case acordada = "acordada"
    case cancelada = "cancelada"
}
