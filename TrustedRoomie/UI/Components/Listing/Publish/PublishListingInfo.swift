//
//  PublishListingInfo.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección del formulario con lo básico del anuncio: título, precio, lugares para inquilinos y descripción.
/// Equivalente en SwiftUI al composable `PublishListingInfo` de Jetpack Compose (`ui.components.listing.publish`).
struct PublishListingInfo: View {
    @Binding private var listing: Listing
    @Binding private var property: Property
    private let showsErrors: Bool

    // El modelo guarda números; aquí se conserva lo que se va escribiendo ("6500.").
    @State private var price: String
    @State private var rooms: String

    init(listing: Binding<Listing>, property: Binding<Property>, showsErrors: Bool) {
        _listing = listing
        _property = property
        self.showsErrors = showsErrors
        _price = State(initialValue: listing.wrappedValue.price.inputText)
        _rooms = State(initialValue: Double(listing.wrappedValue.roomsCount).inputText)
    }

    var body: some View {
        BaseListingCardSection(label: "listing.publish.section.about", rightItem: {
            Text("listing.publish.required_note")
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.mute)
        }) {
            VStack(spacing: 12) {
                RequiredInput(label: "listing.publish.title_label", placeHolder: "listing.publish.title_placeholder",
                              text: $listing.title, showsError: showsErrors)
                    .onChange(of: listing.title) { property.name = listing.title }

                RequiredInput(label: "listing.publish.price", placeHolder: "0", text: $price,
                              format: .currency(), showsError: showsErrors, isValid: { (Double($0) ?? 0) > 0 })
                    .onChange(of: price) { listing.price = Double(price) ?? 0 }

                RequiredInput(label: "listing.publish.rooms", placeHolder: "0", text: $rooms,
                              format: .number(allowDecimals: false, maxDigits: 2), showsError: showsErrors,
                              isValid: { ListingViewModel.roomsRange.contains(Int($0) ?? 0) })
                    .onChange(of: rooms) { listing.roomsCount = Int(rooms) ?? 0 }

                InputWithLabel(label: "listing.publish.description_label", placeHolder: "listing.publish.description_placeholder",
                               lines: 3, text: $listing.sizeDescription)
            }
        }
    }
}
