//
//  ProfilePublishPlace.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Opción dentro del perfil para publicar un lugar y convertirse en titular.
/// Equivalente en SwiftUI al composable `ProfilePublishPlaceItem` de Jetpack Compose (`ui.components.profile`).
public struct ProfilePublishPlaceItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    /// Solo para el titular, que no tiene la pestaña Explorar para llegar a su anuncio.
    public var showsMyListings = false

    public var body: some View {
        DashboardSection(title: L10n.string("profile.publish_place.header")) {
            FlatRow(
                title: L10n.string("profile.publish_place.title"),
                subtitle: L10n.string("profile.publish_place.subtitle"),
                action: { router?.navigate(to: HomeRoute.ProfilePublishPlace()) },
                leading: { IconCircle(systemName: "house", tint: .white, background: Color.roomie.pineFill) }
            )

            if showsMyListings {
                FlatRow(
                    title: L10n.string("profile.my_listings.title"),
                    subtitle: L10n.string("profile.my_listings.subtitle"),
                    action: { router?.navigate(to: HomeRoute.ManageListings) },
                    leading: { IconCircle(systemName: "list.bullet") }
                )
            }
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            ProfilePublishPlaceItem()
        }
        .padding()
    }
}
