//
//  ChatConversationCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Tarjeta de conversación con el titular en la lista de chats.
/// Equivalente en SwiftUI al composable `ChatTenantConversationCard` de Jetpack Compose (`ui.components.chats`).
public struct ChatTenantConversationCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var initials: String
    public var name: String
    public var statusText: String
    public var lastMessage: String
    public var time: String
    public var unreadCount: Int
    public var avatarColor: Color
    public var onTap: (() -> Void)?

    public init(
        initials: String = "MR",
        name: String = "Mariana Ruiz",
        statusText: String = "Disponible",
        lastMessage: String = "Hola Diego, la habitación sigue libre. ¿Quieres agendar una visita?",
        time: String = "",
        unreadCount: Int = 0,
        avatarColor: Color = Color.roomie.warn,
        onTap: (() -> Void)? = nil
    ) {
        self.initials = initials
        self.name = name
        self.statusText = statusText
        self.lastMessage = lastMessage
        self.time = time
        self.unreadCount = unreadCount
        self.avatarColor = avatarColor
        self.onTap = onTap
    }

    public var body: some View {
        Button {
            if let onTap {
                onTap()
            } else {
                // router?.navigate(to: AppDestination.messages) // Estructura preparada según Regla 5
            }
        } label: {
            BaseCard {
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(avatarColor)
                            .frame(width: 40, height: 40)

                        Text(initials)
                            .font(.dmSans(.semiBold, size: 15.2))
                            .lineSpacing(22.8 - 15.2)
                            .foregroundStyle(Color.roomie.messageText)
                    }
                    .frame(width: 40, height: 40)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .center, spacing: 8) {
                            Text(name)
                                .font(.dmSans(.semiBold, size: 16))
                                .lineSpacing(24 - 16)
                                .foregroundStyle(Color.roomie.ink)
                                .lineLimit(1)

                            Spacer(minLength: 0)

                            if !statusText.isEmpty {
                                GreenChip(text: statusText)
                            }

                            if !time.isEmpty {
                                Text(time)
                                    .font(.dmSans(.regular, size: 12))
                                    .foregroundStyle(Color.roomie.mute)
                                    .fixedSize()
                            }
                        }
                        .frame(maxWidth: .infinity)

                        HStack(alignment: .center, spacing: 8) {
                            Text(lastMessage)
                                .font(.dmSans(.regular, size: 14))
                                .lineSpacing(20 - 14)
                                .foregroundStyle(Color.roomie.mute)
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if unreadCount > 0 {
                                Text(verbatim: unreadCount > 99 ? "99+" : "\(unreadCount)")
                                    .font(.dmSans(.semiBold, size: 12))
                                    .foregroundStyle(Color.roomie.messageText)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Color.roomie.pine, in: Capsule())
                                    .accessibilityLabel(Text("chats.unread \(unreadCount)"))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }
}

// Typealiases para compatibilidad con la denominación del archivo Kotlin (`ChatConversationCard.kt`).
public typealias ChatConversationCard = ChatTenantConversationCard

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 12) {
            ChatTenantConversationCard()

            ChatTenantConversationCard(
                initials: "CP",
                name: "Carlos Parra",
                statusText: "",
                lastMessage: "Nos vemos mañana a las 5 pm para revisar el contrato.",
                time: "9:15",
                unreadCount: 3
            )
        }
        .padding()
    }
}
