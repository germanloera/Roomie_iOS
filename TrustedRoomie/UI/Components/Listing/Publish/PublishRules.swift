//
//  PublishRules.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección para agregar y gestionar las reglas del lugar en el formulario de publicación.
/// Equivalente en SwiftUI al composable `PublishRules` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishRules: View {
    @ObservedObject public var vm: ListingViewModel

    public var body: some View {
        PublishAddSection(
            title: "listing.rules.title",
            suggestions: ListingSuggestions.rules,
            items: vm.rules.map(\.ruleText)
        ) { names in
            vm.rules = names.enumerated().map { ListingRule(ruleText: $1, displayOrder: $0 + 1) }
        }
    }
}
