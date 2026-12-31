//
//  ListingSuggestions.swift
//  TrustedRoomie
//

import Foundation

/// Sugerencias del formulario de anuncios. Son las mismas que en Android: lo marcado en una app se reconoce en la otra.
enum ListingSuggestions {
    static var amenities: [String] { list("listing.presets.amenities") }
    static var rules: [String] { list("listing.presets.rules") }
    static var places: [String] { list("listing.presets.nearby") }
    static var services: [String] { list("listing.presets.services") }

    private static func list(_ key: String) -> [String] { L10n.string(key).components(separatedBy: "|") }

    /// Compara sin distinguir mayúsculas ni espacios a los lados.
    static func key(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// Sugerencias que ya están en `items`.
    static func picked(from items: [String], suggestions: [String]) -> Set<String> {
        let keys = Set(items.map(key))
        return Set(suggestions.filter { keys.contains(key($0)) })
    }

    /// Lo que no es una sugerencia.
    static func custom(from items: [String], suggestions: [String]) -> [String] {
        let keys = Set(suggestions.map(key))
        return items.filter { !keys.contains(key($0)) }
    }

    /// Una sola lista, sin vacíos ni repetidos: primero lo elegido, en el orden de las sugerencias.
    static func merge(picked: Set<String>, custom: [String], suggestions: [String]) -> [String] {
        var seen: Set<String> = []
        return (suggestions.filter(picked.contains) + custom)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert(key($0)).inserted }
    }

    /// Forma única de una lista, para comparar dos sin que importe el orden en que se eligió.
    static func normalized(_ items: [String], suggestions: [String]) -> [String] {
        merge(picked: picked(from: items, suggestions: suggestions),
              custom: custom(from: items, suggestions: suggestions),
              suggestions: suggestions)
    }
}
