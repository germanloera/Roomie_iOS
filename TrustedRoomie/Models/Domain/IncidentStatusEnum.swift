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
}
