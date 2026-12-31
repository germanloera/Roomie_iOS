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
    @ObservedObject public var vm: ListingViewModel

    public var body: some View {
        PublishAddSection(
            title: "listing.nearby.title",
            suggestions: ListingSuggestions.places,
            items: vm.places.map(\.placeDescription)
        ) { names in
            vm.places = names.map { ListingNearbyPlace(placeDescription: $0) }
        }
    }
}
