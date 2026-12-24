//
//  LocationError.swift
//  TrustedRoomie
//
//  Created by Senior iOS Developer on 11/26/26.
//

import Foundation

/// Errores tipados para el servicio de ubicación y geocodificación.
public enum LocationError: LocalizedError, Equatable, Sendable {
    case servicesDisabled
    case permissionDenied
    case emptyAddress
    case geocodingFailed(String)
    case unableToFindLocation(String)
    case timeout

    public var errorDescription: String? {
        switch self {
        case .servicesDisabled:
            return String(localized: "error.location.services_disabled")
        case .permissionDenied:
            return String(localized: "error.location.permission_denied")
        case .emptyAddress:
            return String(localized: "error.location.empty_address")
        case .geocodingFailed(let reason):
            return String(localized: "error.location.geocoding_failed \(reason)")
        case .unableToFindLocation(let reason):
            return String(localized: "error.location.unable_to_find \(reason)")
        case .timeout:
            return String(localized: "error.location.timeout")
        }
    }

    /// Determina si el error amerita presentar una alerta que redirija a Ajustes de iOS.
    public var requiresSettingsRedirect: Bool {
        switch self {
        case .servicesDisabled, .permissionDenied:
            return true
        default:
            return false
        }
    }
}
