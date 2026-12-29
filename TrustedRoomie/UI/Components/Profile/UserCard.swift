//
//  UserCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Tarjeta principal de perfil de usuario que muestra avatar, nombre, alias, rol y distintivos de verificación y calificación.
/// Equivalente en SwiftUI al composable `UserCard` de Jetpack Compose (`ui.components.profile`).
public struct UserCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var user: User
    /// Sin reseñas llega nil y no se muestra.
    public var averageRating: Double?

    public init(
        user: User = User(),
        averageRating: Double? = nil
    ) {
        self.user = user
        self.averageRating = averageRating
    }

    public var body: some View {
        BaseCard {
            VStack(spacing: 8) {
                InitialsAvatar(initials: user.name.initials(), size: 72)

                Text(user.name)
                    .roomieFont(.title)
                    .foregroundStyle(Color.roomie.ink)
                    .multilineTextAlignment(.center)

                if !user.nickname.orEmpty.isEmpty {
                    Text(user.nickname.orEmpty)
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                }

               
                Text(user.role.label)
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                

                HStack(spacing: 8) {
                    if user.verified {
                        GreenChip(text: "settings.privacy.identity_verified", iconName: "shield_check")
                    }
                    if let averageRating {
                        YellowChip(text: L10n.Roomies.average(averageRating))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            UserCard()
        }
        .padding()
    }
}
