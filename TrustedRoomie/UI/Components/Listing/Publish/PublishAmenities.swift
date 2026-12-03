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
            title: "Amenidades",
            placeHolder: "Ej. lavadora, terraza, cocina equipada o bicicletero.",
            items: vm.amenities,
            itemText: { $0.name },
            onAdd: {
                vm.amenities.append(ListingAmenity())
                vm.updateRules()},
            onUpdate: { index, _, newText in
                vm.amenities[index].name = newText
                vm.updateRules()},
            onRemove: { index, _ in
                vm.amenities.remove(at: index)
                vm.updateRules()
            }
        )
        
    }
}
