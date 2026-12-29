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
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @ObservedObject public var vm : ListingViewModel

    public var body: some View {
        
        
        PublishAddSection(
            title: L10n.string("listing.rules.title"),
            placeHolder: L10n.string("listing.publish.rules_placeholder"),
            items: vm.rules,
            itemText: { $0.ruleText },
            onAdd: {
                vm.rules.append(ListingRule(displayOrder: vm.rules.count))
            },
            onUpdate: { index, _, newText in
                vm.rules[index].ruleText = newText
            },
            onRemove: { index, _ in
                vm.rules.remove(at: index)
            },
            suggestions: L10n.string("listing.presets.rules").components(separatedBy: "|"),
            onAddSuggestion: { vm.rules.append(ListingRule(ruleText: $0, displayOrder: vm.rules.count)) }
        )
        
       
    }
}


