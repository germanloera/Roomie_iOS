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
    @ObservedObject public var vm: ListingViewModel

    public var body: some View {
        PublishAddSection(
            title: "listing.amenities.title",
            suggestions: ListingSuggestions.amenities,
            items: vm.amenities.map(\.name)
        ) { names in
            vm.amenities = names.map { ListingAmenity(name: $0) }
        }
    }
}
