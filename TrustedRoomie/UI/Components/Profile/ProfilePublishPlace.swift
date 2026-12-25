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
        iconName: String = "slider.horizontal.3",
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
        VStack(alignment: .leading, spacing: 8) {
            Text(headerTitle.uppercased())
                .font(.dmSans(.extraBold, size: 13))
                .lineSpacing(19.5 - 13)
                .kerning(0.65)
                .foregroundStyle(Color.roomie.mute)

            SettingOptionItem(
                title: optionTitle,
                subtitle: optionSubtitle,
                systemIcon: iconName,
                iconBackground: Color.roomie.pineContainer,
                iconTint: Color.roomie.pine,
                rightIcon: nil
            ) {
                if let onTap {
                    onTap()
                } else {
                    router?.navigate(to: HomeRoute.ProfilePublishPlace())
                }
            }

            if showsMyListings {
                SettingOptionItem(
                    title: "profile.my_listings.title",
                    subtitle: "profile.my_listings.subtitle",
                    systemIcon: "house",
                    rightIcon: nil
                ) {
                    router?.navigate(to: HomeRoute.ManageListings)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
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
