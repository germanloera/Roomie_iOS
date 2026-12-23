//
//  SupabaseRepository+Chat.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/9/26.
//
import Supabase
import Foundation

nonisolated public enum ChatEvent: Sendable {
    /// Realtime empezó (o volvió) a escuchar: lo enviado antes no llega solo y hay que recargarlo.
    case listening
    case newMessage(ChatMessage)
}

/// Errores del chat con un texto propio para el usuario.
nonisolated public enum ChatError: LocalizedError {
    /// El anuncio ya no admite conversaciones nuevas.
    case listingUnavailable

    public var errorDescription: String? {
        switch self {
        case .listingUnavailable:
            return String(localized: "chats.error.listing_unavailable")
        }
    }
}

/// Motivos por los que un canal deja de servir y hay que abrir otro.
nonisolated private enum ChatChannelError: Error {
    case rejected(String)
    case closed
}

private let messagesLimit = 100

// Los ids se pasan siempre a minúsculas: Swift los genera en mayúsculas y Postgres los devuelve en minúsculas.
public extension SupabaseRepository {

    /// Chats del usuario actual, del más reciente al más antiguo.
    func getMyChats() async throws -> [ChatSummary] {
        let client = await provider.awaitClient()
        return try await client.rpc("get_my_chats").execute().value
    }

    /// Devuelve el id del chat del anuncio con su titular; lo crea si no existe.
    func startListingChat(listingId: String) async throws -> String {
        let client = await provider.awaitClient()
        do {
            let chatId: String = try await client
                .rpc("start_listing_chat", params: ["p_listing_id": listingId.lowercased()])
                .execute()
                .value
            return chatId.lowercased()
        } catch let error as PostgrestError where error.message.contains("listing_unavailable") {
            throw ChatError.listingUnavailable
        }
    }

    func markChatRead(chatId: String) async throws {
        let client = await provider.awaitClient()
        try await client.rpc("mark_chat_read", params: ["p_chat_id": chatId.lowercased()]).execute()
    }

    /// Últimos mensajes del chat, del más antiguo al más reciente.
    func getMessages(chatId: String) async throws -> [ChatMessage] {
        let client = await provider.awaitClient()
        let messages: [ChatMessage] = try await client
            .from("chat_messages")
            .select()
            .eq("chat_id", value: chatId.lowercased())
            .order("sent_at", ascending: false)
            .limit(messagesLimit)
            .execute()
            .value
        return messages.reversed()
    }

    /// Envía un mensaje. El `id` lo genera la app: reintentar con el mismo no lo duplica,
    /// aunque el primer intento sí hubiera llegado al servidor.
    func sendMessage(id: String, chatId: String, senderId: String, text: String) async throws -> ChatMessage {
        let client = await provider.awaitClient()
        let message = NewChatMessage(
            id: id.lowercased(),
            chatId: chatId.lowercased(),
            senderUserId: senderId.lowercased(),
            text: text
        )
        let inserted: [ChatMessage] = try await client
            .from("chat_messages")
            .upsert(message, onConflict: "id", ignoreDuplicates: true)
            .select()
            .execute()
            .value
        if let saved = inserted.first { return saved }

        // Vacío: el mensaje ya existía.
        return try await client
            .from("chat_messages")
            .select()
            .eq("id", value: message.id)
            .single()
            .execute()
            .value
    }

    /// Mensajes nuevos en vivo: los de `chatId`, o los de todos los chats del usuario si es nil
    /// (RLS decide cuáles recibe). Si el canal falla, abre otro. Se cierra al dejar de iterar.
    func chatEvents(chatId: String?) -> AsyncStream<ChatEvent> {
        AsyncStream { continuation in
            let task = Task { @MainActor in
                var failures = 0
                while !Task.isCancelled {
                    do {
                        try await self.listen(chatId: chatId?.lowercased()) { event in
                            if case .listening = event { failures = 0 }
                            continuation.yield(event)
                        }
                    } catch {
                        if Task.isCancelled { break }
                        e("chatEvents", error: error)
                    }
                    failures += 1
                    // 2, 4, 8, 16 y 30 segundos como máximo
                    try? await Task.sleep(for: .seconds(min(30, 1 << min(failures, 5))))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Abre un canal y entrega sus eventos hasta que se cancele la tarea o el canal deje de servir.
    private func listen(chatId: String?, onEvent: @escaping @MainActor (ChatEvent) -> Void) async throws {
        let client = await provider.awaitClient()
        // Vacío hasta que `awaitClient()` termina
        let schema = await provider.schema
        let channel = client.channel("chat-\(chatId ?? "all")-\(UUID().uuidString.lowercased())")

        // Se registran antes de suscribirse
        let inserts = channel.postgresChange(
            InsertAction.self,
            schema: schema,
            table: "chat_messages",
            filter: chatId.map { .eq("chat_id", value: $0) }
        )
        let system = channel.system()
        let statuses = channel.statusChange

        let result: Result<Void, any Error>
        do {
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask {
                    for await insert in inserts {
                        do {
                            let message = try insert.decodeRecord(as: ChatMessage.self, decoder: AnyJSON.decoder)
                            await onEvent(.newMessage(message))
                        } catch {
                            await e("chatEvents -> decodeRecord", error: error)
                        }
                    }
                }
                group.addTask {
                    // El canal se da por suscrito antes de que Postgres escuche; este aviso es el definitivo
                    for await message in system {
                        guard message.status == .ok else {
                            throw ChatChannelError.rejected(message.payload["message"]?.stringValue ?? "")
                        }
                        await onEvent(.listening)
                    }
                }
                group.addTask {
                    try await channel.subscribeWithError()

                    // Tras un corte el SDK vuelve a unir el canal, pero si falla no avisa: se queda sin suscribir
                    for await status in statuses where status == .unsubscribed {
                        try await Task.sleep(for: .seconds(5))
                        if channel.status == .unsubscribed { throw ChatChannelError.closed }
                    }
                }
                // El primer error cancela lo demás; `waitForAll` esperaría a que terminaran los otros
                for try await _ in group {}
            }
            result = .success(())
        } catch {
            result = .failure(error)
        }

        // Tarea propia: debe quitar el canal aunque esta se haya cancelado
        await Task { await client.removeChannel(channel) }.value
        try result.get()
    }
}
