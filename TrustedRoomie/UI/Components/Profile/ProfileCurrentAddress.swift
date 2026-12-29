//
//  ProfileCurrentAddress.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección que muestra la dirección o alojamiento actual del usuario en su perfil con acceso a ver los detalles.
/// Equivalente en SwiftUI al composable `ProfileCurrentAddress` de Jetpack Compose (`ui.components.profile`).
public struct ProfileCurrentAddress: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var home: Property
    public var listing: ListingWithProperty?

    public init(home: Property, listing: ListingWithProperty? = nil) {
        self.home = home
        self.listing = listing
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.string("profile.current_address.title").uppercased())
                .font(.dmSans(.extraBold, size: 13))
                .lineSpacing(19.5 - 13)
                .kerning(0.65)
                .foregroundStyle(Color.roomie.mute)

            BaseCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.roomie.pineContainer)
                                .frame(width: 40, height: 40)

                            Image("outline_location_on_24")
                                .renderingMode(.template)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 20, height: 20)
                                .foregroundStyle(Color.roomie.pine)
                        }
                        .frame(width: 40, height: 40)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(home.exactAddress)
                                .font(.dmSans(.semiBold, size: 14))
                                .lineSpacing(20 - 14)
                                .foregroundStyle(Color.roomie.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Text([home.zone, home.city].filter { !$0.isEmpty }.joined(separator: ", "))
                                .font(.dmSans(.regular, size: 12))
                                .lineSpacing(16 - 12)
                                .foregroundStyle(Color.roomie.mute)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if let listing {
                        DefaultButton(
                            text: L10n.string("profile.current_address.view_listing"),
                            iconName: "home_icon_svg",
                            color: Color.roomie.sand,
                            textColor: Color.roomie.pine
                        ) {
                            router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            ProfileCurrentAddress(home: Property(exactAddress: "Orizaba 140", zone: "Roma Norte", city: "CDMX"), listing: ListingWithProperty(id: "1"))
        }
        .padding()
    }
}
