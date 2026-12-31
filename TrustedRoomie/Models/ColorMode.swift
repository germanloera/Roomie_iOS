//
//  ColorMode.swift
//  TrustedRoomie
//

import SwiftUI

/// Apariencia elegida en Preferencias. El `rawValue` se guarda en `UserDefaults`.
enum ColorMode: String, CaseIterable {
    case light, dark, system

    static let storageKey = "colorMode"

    var label: String { L10n.string("settings.color_mode.\(rawValue)") }

    /// `nil` sigue la apariencia del sistema.
    var colorScheme: ColorScheme? {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: nil
        }
    }
}
