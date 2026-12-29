//
//  ChatMessagesTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

/// Equivalente a `ChatMessagesTest.kt` de Android.
struct ChatMessagesTests {
    private let first = Self.message("a", at: "2026-12-22T10:00:00+00:00")
    private let second = Self.message("b", at: "2026-12-22T10:01:00+00:00")
    private let empty: [ChatMessageItem] = []

    /// Un mensaje del servidor seguido de otro que aún se está enviando.
    private var withPending: [ChatMessageItem] {
        [ChatMessageItem(message: Self.message("mine", at: ""), status: .sending)].mergingFromServer([first])
    }

    private static func message(_ id: String, at sentAt: String) -> ChatMessage {
        ChatMessage(id: id, chatId: "c", senderUserId: "u", text: "Hola", sentAt: sentAt)
    }

    @Test("El mismo mensaje por historial y Realtime aparece una vez")
    func mergeDoesNotRepeatMessages() {
        let merged = empty.mergingFromServer([second]).mergingFromServer([first, second])
        #expect(merged.map(\.id) == ["a", "b"])
    }

    @Test("Ordena por instante, no por el texto de la fecha")
    func mergeSortsByInstant() {
        let merged = empty.mergingFromServer([
            Self.message("third", at: "2026-12-22T05:00:01-05:00"),
            Self.message("second", at: "2026-12-22T10:00:00.5+00:00"),
            Self.message("first", at: "2026-12-22T10:00:00+00:00")
        ])
        #expect(merged.map(\.id) == ["first", "second", "third"])
    }

    @Test("Los pendientes van al final")
    func pendingMessagesGoLast() {
        #expect(withPending.map(\.id) == ["a", "mine"])
        #expect(withPending.map(\.status) == [.sent, .sending])
    }

    @Test("Un pendiente confirmado por el servidor no se duplica")
    func confirmedMessageReplacesPending() {
        let merged = withPending.mergingFromServer([Self.message("mine", at: "2026-12-22T10:01:00+00:00")])
        #expect(merged.map(\.id) == ["a", "mine"])
        #expect(merged.allSatisfy { $0.status == .sent })
    }

    @Test("Un fallo que llega tarde no desmarca un mensaje ya enviado")
    func lateFailureKeepsSentStatus() {
        let confirmed = withPending.mergingFromServer([Self.message("mine", at: "2026-12-22T10:01:00+00:00")])
        #expect(confirmed.withPendingStatus(id: "mine", status: .failed) == confirmed)
    }

    @Test("Un pendiente que falla queda marcado")
    func failureMarksPendingMessage() {
        let failed = withPending.withPendingStatus(id: "mine", status: .failed)
        #expect(failed.map(\.status) == [.sent, .failed])
    }

    @Test("El envío no incluye sent_at: la hora la pone el servidor")
    func newMessageOmitsSentAt() throws {
        let data = try JSONEncoder().encode(NewChatMessage(id: "i", chatId: "c", senderUserId: "u", text: "Hola"))
        let json = try JSONDecoder().decode([String: String].self, from: data)
        #expect(json == ["id": "i", "chat_id": "c", "sender_user_id": "u", "text": "Hola"])
    }

    @Test("Un chat sin anuncio se lee sin ubicación ni disponibilidad")
    func chatWithoutListingDecodes() throws {
        let json = """
        {"chat_id":"c","listing_id":null,"listing_title":null,"listing_zone":null,"listing_city":null,
        "listing_status":null,"other_user_id":"o","other_name":"Ana","last_message":null,
        "last_message_at":null,"unread_count":0}
        """
        let chat = try JSONDecoder().decode(ChatSummary.self, from: Data(json.utf8))
        #expect(chat.listingLocation.isEmpty)
        #expect(!chat.isListingAvailable)
    }

    @Test("La búsqueda ignora acentos y mira nombre, zona y mensaje")
    func chatSearch() {
        let chat = ChatSummary(
            chatId: "c", listingZone: "Zona Norte", otherUserId: "o", otherName: "Andrés",
            lastMessage: "Nos vemos mañana", unreadCount: 0
        )
        #expect(["andres", "norte", "MANANA", "  "].allSatisfy(chat.matches))
        #expect(!chat.matches("condesa"))
    }
}
