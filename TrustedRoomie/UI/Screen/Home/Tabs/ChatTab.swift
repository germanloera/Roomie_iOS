//
//  ChatTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Lista de conversaciones. REGISTERED la ve como pestaña; los demás roles la abren desde el encabezado del Home.
/// El marco, el fondo y el título los pone quien la muestra.
/// Equivalente en SwiftUI al composable `ChatTab` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct ChatTab: View {
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @Environment(\.scenePhase) private var scenePhase
    @State private var vm = ChatViewModel()

    public init() {}

    public var body: some View {
        ChatTabContent(
            chatRooms: vm.chatRooms,
            hasLoaded: vm.hasLoaded,
            loadFailed: vm.loadFailed,
            onRetry: { Task { await vm.load() } }
        )
        .task(id: userId) {
            await vm.run(userId: userId)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { vm.reloadIfVisible() }
        }
    }

    private var userId: String? {
        sessionManager?.userId?.lowercased()
    }
}

/// Contenido visual de la lista de conversaciones, con sus estados de carga, vacío y error.
/// Equivalente en SwiftUI al composable `ChatTabContent` de Jetpack Compose.
public struct ChatTabContent: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var chatRooms: [ChatSummary]
    public var hasLoaded: Bool
    public var loadFailed: Bool
    public var onRetry: (() -> Void)?

    public init(
        chatRooms: [ChatSummary],
        hasLoaded: Bool = true,
        loadFailed: Bool = false,
        onRetry: (() -> Void)? = nil
    ) {
        self.chatRooms = chatRooms
        self.hasLoaded = hasLoaded
        self.loadFailed = loadFailed
        self.onRetry = onRetry
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                if chatRooms.isEmpty {
                    placeholder
                }

                ForEach(chatRooms) { chat in
                    ChatConversationCard(
                        initials: chat.otherName.initials(),
                        name: chat.otherName,
                        statusText: chat.isListingAvailable ? "chats.available" : "",
                        lastMessage: chat.lastMessage.orEmpty,
                        time: chat.lastMessageAt?.localTimeOrDate ?? "",
                        unreadCount: chat.unreadCount
                    ) {
                        router?.navigate(to: HomeRoute.Messages(chatId: chat.chatId))
                    }
                }
            }
            .padding(.vertical, 10)
        }
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private var placeholder: some View {
        if loadFailed {
            ChatLoadError(onRetry: onRetry)
        } else if hasLoaded {
            Text("chats.empty")
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
        }
    }
}

/// Aviso de que no se pudo cargar, con reintento. Lo usan la lista y la conversación.
struct ChatLoadError: View {
    var onRetry: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            Text("chats.error.load")
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.center)

            Button {
                onRetry?()
            } label: {
                Text("common.retry")
                    .font(.dmSans(.semiBold, size: 14))
                    .foregroundStyle(Color.roomie.pine)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}
