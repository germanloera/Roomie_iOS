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
        VStack(alignment: .leading, spacing: 10) {
            
            InputWithLabel(label: "listing.publish.title_label", placeHolder: "",
                           text: $listing.title,
                           onTextChanged: {t in
                listing.title = t
                property.name = t
            })
            
                InputWithLabel(label: "listing.publish.description_label", placeHolder: "",
                               text: $listing.sizeDescription,
                               onTextChanged: {t in listing.sizeDescription = t})
            
                InputWithLabel(label: "listing.publish.zone_label", placeHolder: "",
                               text: $property.zone,
                               onTextChanged: {t in property.zone = t})
            
                InputWithLabel(label: "listing.publish.price", placeHolder: "",
                               text: listing.price.inputText,
                               format: .currency(symbol: "$", maxDecimals: 2),
                               onTextChanged: {t in listing.price = Double(t) ?? 0.0
})

                InputWithLabel(label: "listing.publish.rooms", placeHolder: "",
                               text: "\(listing.roomsCount)",
                               format: .number(allowDecimals: false),
                               // La columna es smallint.
                               onTextChanged: {t in listing.roomsCount = min(Int(t) ?? 0, 99)})
          
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}


