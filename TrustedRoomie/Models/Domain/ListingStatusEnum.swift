//
//  ListingStatusEnum.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation

nonisolated public enum ListingStatusEnum: String, Codable, Sendable {
    case disponible = "disponible"
    case pendiente = "pendiente"
    case oculto = "oculto"

    public var label: String {
        switch self {
        case .disponible: return L10n.string("common.available")
        case .pendiente: return L10n.string("common.pending")
        case .oculto: return L10n.string("listing.status.hidden")
        }
    }
}
