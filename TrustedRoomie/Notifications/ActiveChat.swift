//
//  ActiveChat.swift
//  TrustedRoomie
//

import UIKit

/// Conversación que está a la vista. Sus mensajes ya se leen en vivo, así que no generan avisos.
@MainActor
public final class ActiveChat {
    public static let shared = ActiveChat()

    public private(set) var chatId: String?
    private let isAppActive: @MainActor () -> Bool

    public init(isAppActive: @escaping @MainActor () -> Bool = { UIApplication.shared.applicationState == .active }) {
        self.isAppActive = isAppActive
    }

    public func enter(_ chatId: String) {
        self.chatId = chatId.lowercased()
    }

    /// No hace nada si ya se abrió otra conversación.
    public func leave(_ chatId: String) {
        if self.chatId == chatId.lowercased() { self.chatId = nil }
    }

    public func clear() {
        chatId = nil
    }

    /// Con la app inactiva, la conversación no cuenta como a la vista.
    public func shows(_ message: PushMessage) -> Bool {
        guard let chatId, isAppActive() else { return false }
        return message.chatId == chatId
    }
}
