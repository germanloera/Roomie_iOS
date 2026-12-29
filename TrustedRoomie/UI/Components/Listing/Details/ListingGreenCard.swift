//
//  ListingGreenCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Tarjeta verde que muestra el monto de la aportación mensual y el número de habitaciones.
/// Equivalente en SwiftUI al composable `ListingGreenCard` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingGreenCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var monthlyContributionTitle: String
    public var price: String
    public var roomsInfo: String

    public init(
        monthlyContributionTitle: String = L10n.string("listing.detail.monthly_contribution"),
        price: String,
        roomsInfo: String
    ) {
        self.monthlyContributionTitle = monthlyContributionTitle
        self.price = price
        self.roomsInfo = roomsInfo
    }

    public var body: some View {
        BaseGreenCard {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(monthlyContributionTitle)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.white)

                    Text(price)
                        .roomieFont(.display)
                        .foregroundStyle(Color.white)
                }

                Spacer()

                Text(roomsInfo)
                    .roomieFont(.caption)
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.trailing)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            ListingGreenCard(price: "$8,200", roomsInfo: "3 hab.")
        }
        .padding()
    }
}
