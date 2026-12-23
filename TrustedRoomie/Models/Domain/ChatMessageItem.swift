//
//  ChatMessageItem.swift
//  TrustedRoomie
//

import Foundation

nonisolated public enum SendStatus: Sendable {
    case sent
    case sending
    case failed
}

/// Mensaje en pantalla junto con el estado de su envío.
nonisolated public struct ChatMessageItem: Identifiable, Equatable, Sendable {
    public var message: ChatMessage
    public var status: SendStatus

    public var id: String { message.id }

    public init(message: ChatMessage, status: SendStatus = .sent) {
        self.message = message
        self.status = status
    }
}

nonisolated public extension Array where Element == ChatMessageItem {
    /// Une los mensajes del servidor con los que ya están en pantalla, sin repetir ids: el mismo mensaje
    /// puede llegar por el historial, por Realtime y como respuesta del envío.
    /// Los pendientes van al final, porque su hora es la del teléfono y no la del servidor.
    func mergingFromServer(_ incoming: [ChatMessage]) -> [ChatMessageItem] {
        let incomingIds = Set(incoming.map(\.id))
        var sentById: [String: ChatMessage] = [:]
        for item in self where item.status == .sent { sentById[item.id] = item.message }
        for message in incoming { sentById[message.id] = message }

        let sent = sentById.values
            .map { (message: $0, date: $0.sentAt.serverDate ?? .distantPast) }
            .sorted { ($0.date, $0.message.id) < ($1.date, $1.message.id) }
            .map { ChatMessageItem(message: $0.message) }
        let pending = filter { $0.status != .sent && !incomingIds.contains($0.id) }
        return sent + pending
    }

    /// Cambia el estado de un envío, salvo que el servidor ya haya confirmado que llegó.
    func withPendingStatus(id: String, status: SendStatus) -> [ChatMessageItem] {
        map { item in
            guard item.id == id, item.status != .sent else { return item }
            return ChatMessageItem(message: item.message, status: status)
        }
    }
}
