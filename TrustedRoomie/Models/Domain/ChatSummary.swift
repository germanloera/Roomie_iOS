//
//  ChatSummary.swift
//  TrustedRoomie
//

import Foundation

/// Fila de la función `get_my_chats`: un chat visto por el usuario actual.
nonisolated public struct ChatSummary: Decodable, Identifiable, Hashable, Sendable {
    public var chatId: String
    public var listingId: String?
    public var listingTitle: String?
    public var listingZone: String?
    public var listingCity: String?
    /// Se compara como texto para que un estado nuevo en la base no impida leer la lista.
    public var listingStatus: String?
    public var otherUserId: String
    public var otherName: String
    public var lastMessage: String?
    public var lastMessageAt: String?
    public var unreadCount: Int

    public var id: String { chatId }

    /// "Condesa, CDMX", o vacío si el chat no tiene anuncio.
    public var listingLocation: String {
        [listingZone, listingCity]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }

    /// Busca por persona, zona, anuncio o último mensaje, sin distinguir acentos ni mayúsculas.
    public func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return query.isEmpty || [otherName, listingLocation, listingTitle, lastMessage]
            .contains { $0?.localizedStandardContains(query) == true }
    }

    public var isListingAvailable: Bool {
        listingStatus == ListingStatusEnum.disponible.rawValue
    }

    enum CodingKeys: String, CodingKey {
        case chatId = "chat_id"
        case listingId = "listing_id"
        case listingTitle = "listing_title"
        case listingZone = "listing_zone"
        case listingCity = "listing_city"
        case listingStatus = "listing_status"
        case otherUserId = "other_user_id"
        case otherName = "other_name"
        case lastMessage = "last_message"
        case lastMessageAt = "last_message_at"
        case unreadCount = "unread_count"
    }
}
