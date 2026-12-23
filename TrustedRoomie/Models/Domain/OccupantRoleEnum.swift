//
//  OccupantRoleEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum OccupantRoleEnum: String, Codable, CaseIterable, Sendable {
    case new = "NEW"
    case registered = "REGISTERED"
    case tenant = "TENANT"
    case leaseholder = "LEASEHOLDER"
}
