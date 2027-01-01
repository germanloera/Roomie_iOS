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
            onRetry: { await vm.load() }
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
    public var onRetry: (() async -> Void)?
    @State private var query = ""

    public init(
        chatRooms: [ChatSummary],
        hasLoaded: Bool = true,
        loadFailed: Bool = false,
        onRetry: (() async -> Void)? = nil
    ) {
        self.chatRooms = chatRooms
        self.hasLoaded = hasLoaded
        self.loadFailed = loadFailed
        self.onRetry = onRetry
    }

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                let results = chatRooms.filter { $0.matches(query) }
                if chatRooms.isEmpty {
                    placeholder
                } else {
                    InputWithIcon(placeHolder: "chats.search_placeholder", text: $query)
                    if results.isEmpty {
                        Text("chats.search_empty")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    }
                }

                ForEach(results) { chat in
                    ChatConversationCard(
                        initials: chat.otherName.initials(),
                        name: chat.otherName,
                        statusText: chat.isListingAvailable ? L10n.string("chats.available") : "",
                        location: chat.listingLocation,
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
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private var placeholder: some View {
        if loadFailed {
            ChatLoadError(onRetry: onRetry)
        } else if hasLoaded {
            Text("chats.empty")
                .roomieFont(.body)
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
    var onRetry: (() async -> Void)?
    @State private var isRetrying = false

    var body: some View {
        VStack(spacing: 12) {
            Text("chats.error.load")
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.center)

            Button {
                isRetrying = true
                Task {
                    await onRetry?()
                    isRetrying = false
                }
            } label: {
                Text("common.retry")
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.pine)
            }
            .buttonStyle(.plain)
            .formSubmitState(isEnabled: !isRetrying, isSubmitting: isRetrying)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}
