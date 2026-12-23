//
//  OccupantRoleEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

nonisolated public enum OccupantRoleEnum: String, Codable, CaseIterable, Sendable {
    case titular = "LEASEHOLDER"
    case inquilino = "TENANT"

    /// `roomies.occupant_role` también admite `NEW` y `REGISTERED`; se tratan como inquilino
    /// para que una sola fila no impida decodificar la lista completa.
    public init(from decoder: any Decoder) throws {
        let rawValue = try decoder.singleValueContainer().decode(String.self)
        self = OccupantRoleEnum(rawValue: rawValue.uppercased()) ?? .inquilino
    }
}
