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

    /// Solo `LEASEHOLDER` es estable en la base; un valor desconocido se lee como inquilino en vez de fallar.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        self = OccupantRoleEnum(rawValue: rawValue) ?? .tenant
    }
}
