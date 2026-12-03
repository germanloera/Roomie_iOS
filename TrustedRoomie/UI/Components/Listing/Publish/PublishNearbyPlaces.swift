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
    @ObservedObject public var vm : ListingViewModel

    public var body: some View {
        
        PublishAddSection(
            title: "Lugares Cercanos",
            placeHolder: "Ej. gimnasio, escuela, supermercado, metro o parque.",
            items: vm.places,
            itemText: { $0.placeDescription },
            onAdd: {
                vm.places.append(ListingNearbyPlace())
                vm.updateRules()},
            onUpdate: { index, _, newText in
                vm.places[index].placeDescription = newText
                vm.updateRules()},
            onRemove: { index, _ in
                vm.places.remove(at: index)
                vm.updateRules()
            }
        )
    }
}

