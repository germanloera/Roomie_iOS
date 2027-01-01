//
//  ListingInfoSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Sección de información del listing con etiqueta de disponibilidad, valoración con estrellas, título y ubicación.
/// Equivalente en SwiftUI al composable `ListingInfoSection` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingInfoSection: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(\.dynamicTypeSize) private var typeSize
    @ObservedObject public var vm : ListingViewModel

    public var status: String
    /// nil oculta las estrellas.
    public var rating: Float?
    public var title: String
    /// Vacío si el anuncio no tiene precio.
    public var price: String
    public var roomsInfo: String
    public var locationDetails: String
    public var onRatingChanged: ((Float) -> Void)?

    public init(
        status: String,
        rating: Float?,
        title: String,
        price: String = "",
        roomsInfo: String = "",
        locationDetails: String,
        vm : ListingViewModel,
        onRatingChanged: ((Float) -> Void)? = nil
    ) {
        self.status = status
        self.rating = rating
        self.title = title
        self.price = price
        self.roomsInfo = roomsInfo
        self.locationDetails = locationDetails
        self.vm = vm
        self.onRatingChanged = onRatingChanged
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                GreenChip(text: status)

                Spacer()

                if let rating {
                    StarRatingBar(rating: rating) { newRating in
                        onRatingChanged?(newRating)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)

            if !price.isEmpty {
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading))
                    : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
                layout {
                    HStack(alignment: .firstTextBaseline) {
                        Text(price)
                            .roomieFont(.display)
                            .foregroundStyle(Color.roomie.ink)
                        Text("listing.price.per_month_suffix")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                    }
                    if !typeSize.isAccessibilitySize { Spacer() }
                    Text(roomsInfo)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
            }

            Text(title)
                .roomieFont(.heading)
                .foregroundStyle(Color.roomie.ink)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !locationDetails.isEmpty {
                HStack(alignment: .center, spacing: 4) {
                    Image("outline_location_on_24")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                        .foregroundStyle(Color.roomie.mute)

                    Text(locationDetails)
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
