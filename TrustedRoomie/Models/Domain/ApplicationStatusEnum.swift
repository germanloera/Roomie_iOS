//
//  ApplicationStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum ApplicationStatusEnum: String, Codable, CaseIterable, Sendable {
    case contactado = "contactado"
    case invitado = "invitado"
    case declinado = "declinado"
    case aceptado = "aceptado"
}
