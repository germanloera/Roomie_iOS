//
//  PublishNearbyPlaces.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección de lugares cercanos para el flujo de publicación de alojamiento.
/// Equivalente en SwiftUI al composable `PublishNearbyPlaces` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishNearbyPlaces: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var items: [String]
    public var onItemsChanged: ((Int, [String]) -> Void)?

    public init(
        items: [String] = [],
        onItemsChanged: ((Int, [String]) -> Void)? = nil
    ) {
        self.items = items
        self.onItemsChanged = onItemsChanged
    }

    public var body: some View {
        if !items.isEmpty {
            PublishAddSection(
                title: "Lugares Cercanos",
                placeHolder: "Ej. gimnasio, escuela, supermercado, metro o parque.",
                items: items,
                onItemsChanged: onItemsChanged
            )
        } else {
            PublishAddSection(
                title: "Lugares Cercanos",
                placeHolder: "Ej. gimnasio, escuela, supermercado, metro o parque.",
                onItemsChanged: onItemsChanged
            )
        }
    }
}

