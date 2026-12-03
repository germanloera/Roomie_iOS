//
//  ChatMessage.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de mensaje de chat correspondiente a la tabla `chat_messages` en Supabase.
nonisolated public struct ChatMessage: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var chatId: String
    public var senderUserId: String
    public var text: String
    public var sentAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case senderUserId = "sender_user_id"
        case text
        case sentAt = "sent_at"
    }

    public init(
        id: String = "",
        chatId: String = "",
        senderUserId: String = "",
        text: String = "",
        sentAt: String = ""
    ) {
        self.id = id
        self.chatId = chatId
        self.senderUserId = senderUserId
        self.text = text
        self.sentAt = sentAt
    }

    public func copy(
        id: String? = nil,
        chatId: String? = nil,
        senderUserId: String? = nil,
        text: String? = nil,
        sentAt: String? = nil
    ) -> ChatMessage {
        ChatMessage(
            id: id ?? self.id,
            chatId: chatId ?? self.chatId,
            senderUserId: senderUserId ?? self.senderUserId,
            text: text ?? self.text,
            sentAt: sentAt ?? self.sentAt
        )
    }
}
