//
//  MessageViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Conversación de un chat: historial, mensajes en vivo y envíos.
/// Equivalente en SwiftUI a `MessageViewModel` de Jetpack Compose (`ui.vm`).
@Observable
@MainActor
public final class MessageViewModel {

    /// Límite que también valida la política de `chat_messages`.
    private static let maxMessageLength = 2000

    public private(set) var chat: ChatSummary?
    /// Del más antiguo al más reciente.
    public private(set) var messages: [ChatMessageItem] = []
    public private(set) var userId = ""
    public private(set) var hasLoaded = false
    public private(set) var loadFailed = false
    public var draft = ""
    /// Invitación sin responder entre los dos participantes.
    public private(set) var pendingInvitation: Invitation?
    /// Anuncio del chat, solo si el usuario es su titular y todavía puede invitar.
    public private(set) var invitableListing: ListingWithProperty?

    private let chatId: String
    private let repository: any SupabaseRepositoryProtocol
    private let notificationRepository: any NotificationRepository
    private let activeChat: ActiveChat
    @ObservationIgnored private var isVisible = false
    @ObservationIgnored private var isAppActive = true

    public init(
        chatId: String,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        notificationRepository: (any NotificationRepository)? = nil,
        activeChat: ActiveChat? = nil
    ) {
        self.chatId = chatId.lowercased()
        self.repository = supabaseRepository
        self.notificationRepository = notificationRepository ?? NotificationRepositoryImpl.shared
        self.activeChat = activeChat ?? .shared
    }

    // MARK: - Carga y mensajes en vivo

    /// Carga la conversación y escucha mensajes nuevos hasta que se cancele la tarea (la pantalla deja de verse).
    public func run(userId: String) async {
        self.userId = userId.lowercased()
        isVisible = true
        activeChat.enter(chatId)
        defer {
            isVisible = false
            activeChat.leave(chatId)
        }
        clearNotifications()

        async let chat: Void = loadChat()
        async let history: Void = loadMessages()

        for await event in repository.chatEvents(chatId: chatId) {
            switch event {
            case .listening:
                await reload()
            case .newMessage(let message):
                messages = messages.mergingFromServer([message])
                if !isMine(message) { await markRead() }
            }
        }
        _ = await (chat, history)
    }

    /// La tarea de la pantalla sigue viva en segundo plano, así que al volver hay que recargar lo que se perdió.
    public func setAppActive(_ isActive: Bool) {
        let wasActive = isAppActive
        isAppActive = isActive
        guard isActive, !wasActive, isVisible else { return }
        clearNotifications()
        Task { await reload() }
    }

    public func reload() async {
        if chat == nil { await loadChat() }
        await loadMessages()
    }

    private func loadChat() async {
        do {
            chat = try await repository.getMyChats().first { $0.chatId == chatId }
        } catch {
            log(error, in: "loadChat")
        }
        await loadInvitation()
    }

    private func loadInvitation() async {
        guard let chat, let listingId = chat.listingId else { return }
        do {
            let pending = try await repository.getPendingInvitation(
                listingId: listingId,
                recipientIds: [userId, chat.otherUserId]
            )
            let listing = pending == nil ? try await repository.getListing(id: listingId) : nil
            pendingInvitation = pending
            invitableListing = listing?.isOwned(by: userId) == true ? listing : nil
        } catch {
            log(error, in: "loadInvitation")
        }
    }

    private func loadMessages() async {
        do {
            let history = try await repository.getMessages(chatId: chatId)
            messages = messages.mergingFromServer(history)
            hasLoaded = true
            loadFailed = false
            await markRead()
        } catch {
            guard !Task.isCancelled else { return }
            log(error, in: "loadMessages")
            loadFailed = true
        }
    }

    /// Solo cuenta como leído si el usuario puede estar viendo la conversación.
    private func markRead() async {
        guard isVisible, isAppActive else { return }
        do {
            try await repository.markChatRead(chatId: chatId)
        } catch {
            log(error, in: "markRead")
        }
    }

    /// Marca como leídos los avisos de esta conversación y los retira del Centro de notificaciones.
    private func clearNotifications() {
        guard isAppActive else { return }
        Task {
            do {
                try await notificationRepository.markChatAsRead(chatId: chatId)
            } catch {
                log(error, in: "clearNotifications")
            }
        }
    }

    // MARK: - Envío

    public func isMine(_ message: ChatMessage) -> Bool {
        message.senderUserId == userId
    }

    public var isDraftTooLong: Bool {
        // Postgres cuenta puntos de código, no caracteres compuestos
        trimmedDraft.unicodeScalars.count > Self.maxMessageLength
    }

    public var canSend: Bool {
        !userId.isEmpty && !trimmedDraft.isEmpty && !isDraftTooLong
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func send() {
        guard canSend else { return }
        let message = ChatMessage(
            id: UUID().uuidString.lowercased(),
            chatId: chatId,
            senderUserId: userId,
            text: trimmedDraft
        )
        draft = ""
        messages.append(ChatMessageItem(message: message, status: .sending))
        deliver(message)
    }

    /// Reintenta con el mismo id: si el primer intento sí llegó, no se duplica.
    public func retry(_ item: ChatMessageItem) {
        guard item.status == .failed else { return }
        messages = messages.withPendingStatus(id: item.id, status: .sending)
        deliver(item.message)
    }

    /// Tarea propia: salir de la pantalla no debe cortar un envío.
    private func deliver(_ message: ChatMessage) {
        Task {
            do {
                let saved = try await repository.sendMessage(
                    id: message.id,
                    chatId: message.chatId,
                    senderId: message.senderUserId,
                    text: message.text
                )
                messages = messages.mergingFromServer([saved])
            } catch {
                log(error, in: "sendMessage")
                messages = messages.withPendingStatus(id: message.id, status: .failed)
            }
        }
    }

    private func log(_ error: any Error, in name: String) {
        guard !Task.isCancelled else { return }
        e("MessageViewModel -> \(name)", error: error)
    }
}
