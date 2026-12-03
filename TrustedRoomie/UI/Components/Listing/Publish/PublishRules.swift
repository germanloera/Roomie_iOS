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
    @State private var vm = ListingViewModel()


    public var body: some View {
        
        
        PublishAddSection(
            title: "Reglas del lugar",
            placeHolder: "Agrega reglas para establecer expectativas claras.",
            items: vm.rules,
            itemText: { $0.ruleText },
            onAdd: {
                vm.rules.append(ListingRule(displayOrder: vm.rules.count))
                vm.updateRules()},
            onUpdate: { index, _, newText in
                vm.rules[index].ruleText = newText
                vm.updateRules()},
            onRemove: { index, _ in
                vm.rules.remove(at: index)
                vm.updateRules()
            }
        )
        
        
           /* PublishAddSection(
                title: "Reglas del lugar",
                placeHolder: "Agrega reglas para establecer expectativas claras.",
                items: rules,
                onItemsChanged: onRulesChanged
            )*/
       
    }
}


