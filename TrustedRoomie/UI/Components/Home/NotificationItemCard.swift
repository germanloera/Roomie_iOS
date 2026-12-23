//
//  NotificationItemCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Tarjeta de un aviso en la bandeja, con icono, título, detalle y punto de no leído.
/// Equivalente en SwiftUI al composable `NotificationItemCard` de Jetpack Compose (`ui.components.home`).
public struct NotificationItemCard: View {
    public var title: String
    public var message: String
    public var isUnread: Bool
    /// Imagen de Assets.
    public var iconName: String
    public var onTap: () -> Void

    public init(
        title: String,
        message: String,
        isUnread: Bool,
        iconName: String,
        onTap: @escaping () -> Void = {}
    ) {
        self.title = title
        self.message = message
        self.isUnread = isUnread
        self.iconName = iconName
        self.onTap = onTap
    }

    public var body: some View {
        Button(action: onTap) {
            BaseCard {
                HStack(spacing: 12) {
                    NotificationIcon(name: iconName)
                    NotificationText(title: title, subtitle: message)

                    if isUnread {
                        Circle()
                            .fill(Color.roomie.clay)
                            .frame(width: 8, height: 8)
                            .accessibilityLabel("notifications.unread")
                    }
                }
                .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 12) {
            NotificationItemCard(
                title: "Andrés Vela",
                message: "Hola Diego, la habitación sigue libre…",
                isUnread: true,
                iconName: "message"
            )
            NotificationItemCard(
                title: "Pago confirmado",
                message: "Luz · $450.00",
                isUnread: false,
                iconName: "payments_icon"
            )
        }
        .padding()
    }
}
