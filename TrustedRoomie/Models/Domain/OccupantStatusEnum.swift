//
//  OccupantStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum OccupantStatusEnum: String, Codable, CaseIterable, Sendable {
    case activo = "activo"
    case salidaPropuesta = "salida_propuesta"
    case finalizado = "finalizado"
}
