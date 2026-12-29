//
//  ProfileCurrentAddress.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Casa donde vive el usuario, con acceso a su anuncio si tiene.
public struct ProfileCurrentAddress: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var home: Property
    public var listing: ListingWithProperty?

    public init(home: Property, listing: ListingWithProperty? = nil) {
        self.home = home
        self.listing = listing
    }

    public var body: some View {
        ProfileSection(title: L10n.string("profile.current_address.title")) {
            ProfileCard {
                VStack(spacing: 16) {
                    ProfileRow(
                        icon: Image("outline_location_on_24"),
                        title: home.exactAddress,
                        subtitle: [home.zone, home.city].filter { !$0.isEmpty }.joined(separator: ", ")
                    )

                    if let listing {
                        DefaultButton(
                            text: "profile.current_address.view_listing",
                            iconName: "home_icon_svg",
                            color: Color.roomie.sand,
                            textColor: Color.roomie.pine
                        ) {
                            router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    ProfileCurrentAddress(
        home: Property(exactAddress: "Orizaba 140", zone: "Roma Norte", city: "CDMX"),
        listing: ListingWithProperty(id: "1")
    )
    .padding()
    .bg()
}
