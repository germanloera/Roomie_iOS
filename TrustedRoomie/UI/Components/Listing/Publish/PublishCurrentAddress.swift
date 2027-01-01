//
//  PublishCurrentAddress.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección para ingresar la dirección del alojamiento durante el flujo de publicación, con aviso de privacidad.
/// Equivalente en SwiftUI al composable `PublishCurrentAddress` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishCurrentAddress: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject public var vm : ListingViewModel
    let showsErrors: Bool

    public var body: some View {
        // Con letra de accesibilidad no caben uno al lado del otro.
        let pair = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))

        BaseListingCardSection(label: "listing.publish.section.location", rightItem: {
            
            PublishAdd(text: L10n.string("listing.publish.use_current_address"), systemIcon: "location") {
                vm.getLocationAddress()
            }
            .formSubmitState(isEnabled: !vm.isLocating, isSubmitting: vm.isLocating)
        }) {
            VStack(alignment: .leading, spacing: 10) {
                RequiredInput(label: "listing.publish.zone_label", placeHolder: "listing.publish.zone_placeholder",
                              text: $vm.property.zone, showsError: showsErrors)

                RequiredInput(label: "common.address", placeHolder: "listing.publish.address_placeholder",
                              text: $vm.property.exactAddress, showsError: showsErrors)

                InputWithLabel(
                    label: "common.address_2",
                    placeHolder: "listing.publish.address_2_placeholder",
                    text: $vm.property.address2
                )

                RequiredInput(label: "listing.publish.city", placeHolder: "listing.publish.city_placeholder",
                              text: $vm.property.city, showsError: showsErrors)

                pair {
                    InputWithLabel(
                        label: "listing.publish.state",
                        placeHolder: "listing.publish.state_placeholder",
                        text: $vm.property.state
                    )
                    .frame(maxWidth: .infinity)

                    InputWithLabel(
                        label: "listing.publish.zip",
                        placeHolder: "06700",
                        text: $vm.property.zip
                    )
                    .frame(maxWidth: .infinity)
                }

                // Privacy notice banner
                HStack(alignment: .top, spacing: 8) {
                    Image("lock_white")
                        .renderingMode(.template)
                        .foregroundStyle(Color.roomie.pine)
                        .padding(.top, 2)

                    Text("listing.publish.address_disclaimer")
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.pine)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.roomie.pineContainer)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}


