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
    public var avatarColor: Color

    public init(
        user: User = User(),
        averageRating: Double? = nil,
        avatarColor: Color = Color.roomie.warn
    ) {
        self.user = user
        self.averageRating = averageRating
        self.avatarColor = avatarColor
    }

    public var body: some View {
        BaseCard {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(avatarColor)
                        .frame(width: 72, height: 72)

                    Text(user.name.initials())
                        .font(.dmSans(.semiBold, size: 27.36))
                        .lineSpacing(41.04 - 27.36)
                        .foregroundStyle(Color.roomie.messageText)
                }
                .frame(width: 72, height: 72)

                Text(user.name)
                    .font(.fraunces(.semiBold, size: 24))
                    .lineSpacing(32 - 24)
                    .foregroundStyle(Color.roomie.ink)
                    .multilineTextAlignment(.center)

                if !user.nickname.orEmpty.isEmpty {
                    Text(user.nickname.orEmpty)
                        .font(.dmSans(.regular, size: 14))
                        .lineSpacing(20 - 14)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                }

               
                Text(user.role.label)
                        .font(.dmSans(.regular, size: 14))
                        .lineSpacing(20 - 14)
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
