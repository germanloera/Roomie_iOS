//
//  PublishListingInfo.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección del formulario de publicación para ingresar información básica del anuncio (título, descripción, zona y lugares).
/// Equivalente en SwiftUI al composable `PublishListingInfo` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishListingInfo: View {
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
        VStack(alignment: .leading, spacing: 8) {
            BaseListingCardSection(label: "listing.publish.section.about") {
                VStack(spacing: 12) {
                    InputWithLabel(label: "listing.publish.title_label", text: $listing.title, onTextChanged: { property.name = $0 })
                    InputWithLabel(label: "listing.publish.zone_label", text: $property.zone)
                    InputWithLabel(label: "listing.publish.description_label", lines: 3, text: $listing.sizeDescription)
                }
            }

            BaseListingCardSection(label: "listing.publish.section.rent") {
                VStack(spacing: 16) {
                    InputWithLabel(label: "listing.publish.price",
                                   text: listing.price.inputText,
                                   format: .currency(symbol: "$", maxDecimals: 2),
                                   onTextChanged: { listing.price = Double($0) ?? 0.0 })

                    // La columna es smallint.
                    Stepper(value: $listing.roomsCount, in: 1...99) {
                        HStack {
                            Text("listing.publish.rooms")
                                .foregroundStyle(Color.roomie.mute)
                            Spacer()
                            Text(listing.roomsCount, format: .number)
                                .foregroundStyle(Color.roomie.ink)
                                .monospacedDigit()
                        }
                        .roomieFont(.bodyStrong)
                    }
                }
            }
        }
    }
}

