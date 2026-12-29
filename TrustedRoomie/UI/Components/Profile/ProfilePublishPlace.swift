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

    public var headerTitle: String
    public var optionTitle: String
    public var optionSubtitle: String
    public var iconName: String
    /// Solo para el titular, que no tiene la pestaña Explorar para llegar a su anuncio.
    public var showsMyListings: Bool
    public var onTap: (() -> Void)?

    public init(
        headerTitle: String = L10n.string("profile.publish_place.header"),
        optionTitle: String = L10n.string("profile.publish_place.title"),
        optionSubtitle: String = L10n.string("profile.publish_place.subtitle"),
        iconName: String = "house",
        showsMyListings: Bool = false,
        onTap: (() -> Void)? = nil
    ) {
        self.headerTitle = headerTitle
        self.optionTitle = optionTitle
        self.optionSubtitle = optionSubtitle
        self.iconName = iconName
        self.showsMyListings = showsMyListings
        self.onTap = onTap
    }

    public var body: some View {
        ProfileSection(title: headerTitle) {
            Button {
                if let onTap {
                    onTap()
                } else {
                    router?.navigate(to: HomeRoute.ProfilePublishPlace())
                }
            } label: {
                row(optionTitle, optionSubtitle, icon: iconName, tileColor: Color.roomie.pineFill, iconColor: .white, subtitleColor: Color.roomie.onPineContainer)
                    .padding(16)
                    .background(Color.roomie.pineContainer, in: RoomieShapes.large)
            }
            .buttonStyle(DefaultButtonStyle())

            if showsMyListings {
                Button {
                    router?.navigate(to: HomeRoute.ManageListings)
                } label: {
                    ProfileCard {
                        row(L10n.string("profile.my_listings.title"), L10n.string("profile.my_listings.subtitle"), icon: "list.bullet")
                    }
                }
                .buttonStyle(DefaultButtonStyle())
            }
        }
    }

    private func row(
        _ title: String,
        _ subtitle: String,
        icon: String,
        tileColor: Color = Color.roomie.pineContainer,
        iconColor: Color = Color.roomie.pine,
        subtitleColor: Color = Color.roomie.mute
    ) -> some View {
        HStack(spacing: 12) {
            ProfileRow(
                icon: Image(systemName: icon),
                title: title,
                subtitle: subtitle,
                tileColor: tileColor,
                iconColor: iconColor,
                subtitleColor: subtitleColor
            )

            Image("outline_chevron_right_24")
                .renderingMode(.template)
                .foregroundStyle(Color.roomie.pine)
                .accessibilityHidden(true)
        }
    }
}

public typealias ProfilePublishPlace = ProfilePublishPlaceItem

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
