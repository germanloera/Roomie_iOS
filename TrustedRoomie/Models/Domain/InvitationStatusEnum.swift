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

    public var label: String {
        switch self {
        case .pendiente: return L10n.string("home.invitation.pending")
        case .aceptada: return L10n.string("home.invitation.accepted")
        case .rechazada: return L10n.string("home.invitation.rejected")
        }
    }
}
