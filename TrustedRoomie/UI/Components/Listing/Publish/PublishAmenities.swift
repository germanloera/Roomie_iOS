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
    @ObservedObject public var vm : ListingViewModel


    public var body: some View {
        PublishAddSection(
            title: L10n.string("listing.amenities.title"),
            placeHolder: L10n.string("listing.publish.amenities_placeholder"),
            items: vm.amenities,
            itemText: { $0.name },
            onAdd: {
                vm.amenities.append(ListingAmenity())
                },
            onUpdate: { index, _, newText in
                vm.amenities[index].name = newText
            },
            onRemove: { index, _ in
                vm.amenities.remove(at: index)
            },
            suggestions: L10n.string("listing.presets.amenities").components(separatedBy: "|"),
            onAddSuggestion: { vm.amenities.append(ListingAmenity(name: $0)) }
        )
        
    }
}
