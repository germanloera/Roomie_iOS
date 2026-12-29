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
            title: L10n.string("listing.nearby.title"),
            placeHolder: L10n.string("listing.publish.nearby_placeholder"),
            items: vm.places,
            itemText: { $0.placeDescription },
            onAdd: {
                vm.places.append(ListingNearbyPlace())
                },
            onUpdate: { index, _, newText in
                vm.places[index].placeDescription = newText
                },
            onRemove: { index, _ in
                vm.places.remove(at: index)
               
            },
            suggestions: L10n.string("listing.presets.nearby").components(separatedBy: "|"),
            onAddSuggestion: { vm.places.append(ListingNearbyPlace(placeDescription: $0)) }
        )
    }
}

