//
//  IncidentStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum IncidentStatusEnum: String, Codable, CaseIterable, Sendable {
    case abierto = "abierto"
    case resuelto = "resuelto"

    public var label: String {
        switch self {
        case .abierto: L10n.string("home.incident.open")
        case .resuelto: L10n.string("home.incident.resolved")
        }
    }
}
