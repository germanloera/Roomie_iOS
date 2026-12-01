//
//  InvitationStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum InvitationStatusEnum: String, Codable, CaseIterable, Sendable {
    case pendiente = "pendiente"
    case aceptada = "aceptada"
    case rechazada = "rechazada"
}
