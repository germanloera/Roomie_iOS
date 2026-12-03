//
//  PublishAmenities.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección de amenidades para el flujo de publicación de alojamiento.
/// Equivalente en SwiftUI al composable `PublishAmenities` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishAmenities: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var items: [String]
    public var onItemsChanged: ((Int, [String]) -> Void)?

    public init(
        items: [String],
        onItemsChanged: ((Int, [String]) -> Void)? = nil
    ) {
        self.items = items
        self.onItemsChanged = onItemsChanged
    }

    public var body: some View {
        if !items.isEmpty {
            PublishAddSection(
                title: "Amenidades",
                placeHolder: "Ej. lavadora, terraza, cocina equipada o bicicletero.",
                items: items,
                onItemsChanged: onItemsChanged
            )
        } else {
            PublishAddSection(
                title: "Amenidades",
                placeHolder: "Ej. lavadora, terraza, cocina equipada o bicicletero.",
                onItemsChanged: onItemsChanged
            )
        }
    }
}
