//
//  ListingAmenitiesCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Tarjeta que muestra la lista de amenidades del alojamiento.
/// Equivalente en SwiftUI al composable `ListingAmenitiesCard` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingAmenitiesCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @ObservedObject private var vm = ListingViewModel()

    public var label: String
  
    public init(
        vm :ListingViewModel,
        label: String = L10n.string("listing.amenities.title")
    ) {
        self.vm = vm
        self.label = label
    }

    public var body: some View {
        if vm.amenities.isEmpty {
            EmptyView()
        }else{
            
            BaseListingCardSection(label: label) {
                VStack(spacing: 0) {
                    ForEach(Array(vm.amenities.enumerated()), id: \.offset) { _, item in
                        ListingRuleItem(item: item.name)
                    }
                }
            }
        }
    }
}



