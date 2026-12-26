//
//  MessageScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla de conversación de chat individual entre usuarios.
/// Equivalente en SwiftUI al composable `MessageScreen` de Jetpack Compose (`ui.screen`).
@MainActor
public struct MessageScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @Environment(\.scenePhase) private var scenePhase
    @State private var vm: MessageViewModel
    @State private var scrollPosition = ScrollPosition(edge: .bottom)
    @State private var isNearBottom = true

    public init(chatId: String) {
        _vm = State(initialValue: MessageViewModel(chatId: chatId))
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let chat = vm.chat, !chat.listingLocation.isEmpty {
                RoomInfoPill(
                    prefix: L10n.string("chats.listing_prefix"),
                    location: chat.listingLocation,
                    statusText: chat.isListingAvailable ? "chats.available" : ""
                )
            }

            if let invitation = vm.pendingInvitation {
                BaseSimpleButton(text: "invitation.view", iconName: "outline_mail_24") {
                    router?.navigate(to: HomeRoute.InvitationDetail(id: invitation.id))
                }
            } else if let chat = vm.chat, let listing = vm.invitableListing {
                BaseSimpleButton(text: "roomies.invite.button", iconName: "outline_mail_24") {
                    router?.navigate(to: HomeRoute.SendInvite(chat: chat, listing: listing))
                }
            }

            messageList

            if vm.isDraftTooLong {
                Text("chats.error.too_long")
                    .font(.dmSans(.regular, size: 12))
                    .foregroundStyle(Color.roomie.error)
            }

            ChatMessageBox(text: $vm.draft, isSendEnabled: vm.canSend, onSend: { _ in vm.send() })
        }
        .header(title: vm.chat?.otherName, subtitle: vm.chat?.listingTitle)
        .task(id: userId) {
            guard let userId else { return }
            await vm.run(userId: userId)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            vm.setAppActive(phase == .active)
        }
    }

    private var userId: String? {
        sessionManager?.userId?.lowercased()
    }

    private var messageList: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                if vm.messages.isEmpty {
                    if vm.loadFailed {
                        ChatLoadError { Task { await vm.reload() } }
                    } else if !vm.hasLoaded {
                        ProgressView().padding(.top, 40)
                    }
                }

                ForEach(vm.messages) { item in
                    balloon(item)
                }
            }
            .padding(.bottom, 10)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .scrollPosition($scrollPosition)
        .defaultScrollAnchor(.bottom, for: .initialOffset)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentSize.height - geometry.visibleRect.maxY < 120
        } action: { _, nearBottom in
            isNearBottom = nearBottom
        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.containerSize.height
        } action: { _, _ in
            // El teclado reduce el espacio: el último mensaje debe seguir a la vista
            if isNearBottom { scrollPosition.scrollTo(edge: .bottom) }
        }
        .onChange(of: vm.messages.last?.id) { previousId, _ in
            guard let last = vm.messages.last else { return }
            if previousId == nil {
                // Primera carga: sin animación, para que el hueco que ocupa la cabecera no la corte
                isNearBottom = true
                scrollPosition.scrollTo(edge: .bottom)
            } else if isNearBottom || vm.isMine(last.message) {
                // Si el usuario está leyendo mensajes antiguos, uno ajeno no lo mueve de su sitio
                withAnimation { scrollPosition.scrollTo(edge: .bottom) }
            }
        }
    }

    @ViewBuilder
    private func balloon(_ item: ChatMessageItem) -> some View {
        if vm.isMine(item.message) {
            switch item.status {
            case .sent:
                ChatBalloonRight(text: item.message.text, time: item.message.sentAt.localTime)
            case .sending:
                ChatBalloonRight(text: item.message.text, time: L10n.string("chats.sending"))
            case .failed:
                ChatBalloonRight(text: item.message.text, time: L10n.string("chats.failed")) {
                    vm.retry(item)
                }
            }
        } else {
            ChatBalloonLeft(text: item.message.text, time: item.message.sentAt.localTime)
        }
    }
}

#Preview {
    NavigationStack {
        MessageScreen(chatId: "")
    }
    .environment(NavigationRouter())
    .environment(UserSessionManager.shared)
}
