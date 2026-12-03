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

    @Binding private var rules: [ListingRule]
    public var onRulesChanged: (([String]) -> Void)?

    /// Inicializador con binding externo para el formulario.
    public init(
        rules: Binding<[ListingRule]>,
        onRulesChanged: (([String]) -> Void)? = nil
    ) {
        self._rules = rules
        self.onRulesChanged = onRulesChanged
    }



    public var body: some View {
            PublishAddSection(
                title: "Reglas del lugar",
                placeHolder: "Agrega reglas para establecer expectativas claras.",
                items: $rules,
                onItemsChanged: onRulesChanged
            )
       
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        PublishRules()
            .padding()
    }
}
