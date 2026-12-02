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
    
    @Binding private var listing: Listing
    @Binding private var property: Property

    public init(
        listing: Binding<Listing>,
        property: Binding<Property>
    ) {
        self._listing = listing
        self._property = property
    }



    public var body: some View {
        BaseListingCardSection(label: "common.address") {
            VStack(alignment: .leading, spacing: 10) {
                InputWithLabel(
                    label: "common.address",
                    placeHolder: "6515 Yale St",
                    text: $property.exactAddress
                )

                InputWithLabel(
                    label: "common.address_2",
                    placeHolder: "Apt 123",
                    text: $property.address2
                )

                InputWithLabel(
                    label: "City",
                    placeHolder: "Detroit",
                    text: $property.city
                )

                HStack(spacing: 12) {
                    InputWithLabel(
                        label: "State",
                        placeHolder: "MI",
                        text: $property.state
                    )
                    .frame(maxWidth: .infinity)

                    InputWithLabel(
                        label: "Zip",
                        placeHolder: "00000",
                        text: $property.zip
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


