//
//  ChatParticipant.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de participante de chat correspondiente a la tabla `chat_participants` en Supabase.
nonisolated public struct ChatParticipant: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var chatId: String
    public var userId: String
    public var joinedAt: String
    public var lastReadAt: String?

    enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case userId = "user_id"
        case joinedAt = "joined_at"
        case lastReadAt = "last_read_at"
    }

    public init(
        id: String = "",
        chatId: String = "",
        userId: String = "",
        joinedAt: String = "",
        lastReadAt: String? = nil
    ) {
        self.id = id
        self.chatId = chatId
        self.userId = userId
        self.joinedAt = joinedAt
        self.lastReadAt = lastReadAt
    }

    public func copy(
        id: String? = nil,
        chatId: String? = nil,
        userId: String? = nil,
        joinedAt: String? = nil,
        lastReadAt: String? = nil
    ) -> ChatParticipant {
        ChatParticipant(
            id: id ?? self.id,
            chatId: chatId ?? self.chatId,
            userId: userId ?? self.userId,
            joinedAt: joinedAt ?? self.joinedAt,
            lastReadAt: lastReadAt ?? self.lastReadAt
        )
    }
}
