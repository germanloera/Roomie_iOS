//
//  NewChatMessage.swift
//  TrustedRoomie
//

import Foundation

/// Datos para insertar en `chat_messages`. No lleva `sent_at`: la hora la pone el servidor y enviarla da 403.
nonisolated public struct NewChatMessage: Encodable, Sendable {
    public var id: String
    public var chatId: String
    public var senderUserId: String
    public var text: String

    enum CodingKeys: String, CodingKey {
        case id
        case chatId = "chat_id"
        case senderUserId = "sender_user_id"
        case text
    }
}
