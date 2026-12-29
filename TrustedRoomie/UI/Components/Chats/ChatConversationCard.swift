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
    /// Zona del anuncio.
    public var location: String
    public var lastMessage: String
    public var time: String
    public var unreadCount: Int
    public var onTap: (() -> Void)?

    public init(
        initials: String = "MR",
        name: String = "Mariana Ruiz",
        statusText: String = L10n.string("chats.available"),
        location: String = "",
        lastMessage: String = L10n.string("sample.chat_message"),
        time: String = "",
        unreadCount: Int = 0,
        onTap: (() -> Void)? = nil
    ) {
        self.initials = initials
        self.name = name
        self.statusText = statusText
        self.location = location
        self.lastMessage = lastMessage
        self.time = time
        self.unreadCount = unreadCount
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
            HStack(alignment: .center, spacing: 12) {
                InitialsAvatar(initials: initials, size: 48)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(name)
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(Color.roomie.ink)
                            .lineLimit(1)

                        Spacer(minLength: 0)

                        if !time.isEmpty {
                            Text(time)
                                .roomieFont(.caption)
                                .foregroundStyle(Color.roomie.mute)
                                .fixedSize()
                        }
                    }
                    .frame(maxWidth: .infinity)

                    if !(location + statusText).isEmpty {
                        HStack(spacing: 6) {
                            Text(location)
                                .foregroundStyle(Color.roomie.mute)
                                .lineLimit(1)
                            if !statusText.isEmpty {
                                Circle().fill(Color.roomie.ok).frame(width: 6, height: 6)
                                    .accessibilityHidden(true)
                                Text(statusText)
                                    .foregroundStyle(Color.roomie.ok)
                                    .fixedSize()
                            }
                        }
                        .roomieFont(.caption)
                    }

                    HStack(alignment: .center, spacing: 8) {
                        Text(lastMessage)
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if unreadCount > 0 {
                            Text(verbatim: unreadCount > 99 ? "99+" : "\(unreadCount)")
                                .roomieFont(.captionStrong)
                                .foregroundStyle(Color.roomie.messageText)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.roomie.pineFill, in: Capsule())
                                .accessibilityLabel(Text("chats.unread \(unreadCount)"))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .flatRow()
            .contentShape(Rectangle())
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
                location: "Condesa",
                lastMessage: "Nos vemos mañana a las 5 pm para revisar el contrato.",
                time: "9:15",
                unreadCount: 3
            )
        }
        .padding()
    }
}
