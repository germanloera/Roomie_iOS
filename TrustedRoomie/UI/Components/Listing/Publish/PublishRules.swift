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

    private var rules: [String]
    public var onRulesChanged: ((Int, [String]) -> Void)?

    /// Inicializador con binding externo para el formulario.
    public init(
        rules: [String],
        onRulesChanged: ((Int, [String]) -> Void)? = nil
    ) {
        self.rules = rules
        self.onRulesChanged = onRulesChanged
    }



    public var body: some View {
            PublishAddSection(
                title: "Reglas del lugar",
                placeHolder: "Agrega reglas para establecer expectativas claras.",
                items: rules,
                onItemsChanged: onRulesChanged
            )
       
    }
}


