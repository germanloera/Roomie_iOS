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
    @ObservedObject public var vm : ListingViewModel

    public var status: String
    /// nil oculta las estrellas.
    public var rating: Float?
    public var title: String
    public var locationDetails: String
    public var onRatingChanged: ((Float) -> Void)?

    public init(
        status: String,
        rating: Float?,
        title: String,
        locationDetails: String,
        vm : ListingViewModel,
        onRatingChanged: ((Float) -> Void)? = nil
    ) {
        self.status = status
        self.rating = rating
        self.title = title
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

            Text(title)
                .font(.fraunces(.regular, size: 26))
                .lineSpacing(32.5 - 26)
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
                        .font(.dmSans(.regular, size: 14))
                        .lineSpacing(20 - 14)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
