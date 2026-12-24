//
//  UserRoleEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation

nonisolated public enum UserRole: String, Codable, Sendable {
    case new = "NEW"
    case registered = "REGISTERED"
    case tenant = "TENANT"
    case leaseholder = "LEASEHOLDER"

    public var label: String {
        switch self {
        case .new: return L10n.string("user.role.new")
        case .registered: return L10n.string("user.role.registered")
        case .tenant: return L10n.string("roomies.chip.tenant")
        case .leaseholder: return L10n.string("roomies.chip.titular")
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        self = UserRole(rawValue: rawValue) ?? .new
    }
}
