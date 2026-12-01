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
}
