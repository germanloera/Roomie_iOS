//
//  IncidentCategoryEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum IncidentCategoryEnum: String, Codable, CaseIterable, Sendable {
    case accidente = "Accidente"
    case multa = "Multa"
    case mantenimiento = "Mantenimiento"
    case servicioNuevo = "Servicio nuevo"

    /// Texto traducido. `rawValue` es lo que se guarda en la base y siempre va en español.
    public var label: String {
        switch self {
        case .accidente: return L10n.string("incident.category.accident")
        case .multa: return L10n.string("incident.category.fine")
        case .mantenimiento: return L10n.string("incident.category.maintenance")
        case .servicioNuevo: return L10n.string("incident.category.new_service")
        }
    }
}
