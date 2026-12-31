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

    private var subtitle: String {
        let area = [home.zone, home.city].filter { !$0.isEmpty }.joined(separator: ", ")
        let link = listing == nil ? "" : L10n.string("profile.current_address.view_listing")
        return [area, link].filter { !$0.isEmpty }.joined(separator: "\n")
    }

    public var body: some View {
        DashboardSection(title: L10n.string("profile.current_address.title")) {
            FlatRow(
                title: home.exactAddress,
                subtitle: subtitle,
                action: listing.map { listing in
                    { router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing)) }
                },
                leading: { IconCircle(systemName: "mappin.and.ellipse") }
            )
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
