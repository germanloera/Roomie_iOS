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
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    
    
    @ObservedObject public var vm : ListingViewModel




    public var body: some View {
        BaseListingCardSection(label: "common.address", rightItem: {
            
            PublishAdd(text: L10n.string("listing.publish.use_current_address"), systemIcon: "location") {
                vm.getLocationAddress()
            }
        }) {
            VStack(alignment: .leading, spacing: 10) {
                InputWithLabel(
                    label: "common.address",
                    placeHolder: "listing.publish.address_placeholder",
                    text: $vm.property.exactAddress
                )

                InputWithLabel(
                    label: "common.address_2",
                    placeHolder: "listing.publish.address_2_placeholder",
                    text: $vm.property.address2
                )

                InputWithLabel(
                    label: "listing.publish.city",
                    placeHolder: "listing.publish.city_placeholder",
                    text: $vm.property.city
                )

                HStack(spacing: 12) {
                    InputWithLabel(
                        label: "listing.publish.state",
                        placeHolder: "listing.publish.state_placeholder",
                        text: $vm.property.state
                    )
                    .frame(maxWidth: .infinity)

                    InputWithLabel(
                        label: "listing.publish.zip",
                        placeHolder: "00000",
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
                        .font(.dmSans(.regular, size: 12))
                        .lineSpacing(16 - 12)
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


