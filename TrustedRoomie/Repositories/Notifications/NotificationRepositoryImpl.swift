//
//  NotificationRepositoryImpl.swift
//  TrustedRoomie
//

import Foundation
import Observation

@Observable
@MainActor
public final class NotificationRepositoryImpl: NotificationRepository {
    public static let shared = NotificationRepositoryImpl()

    public private(set) var notifications: [Notification] = []

    public var unreadCount: Int {
        notifications.count { !$0.isRead }
    }

    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let presenter: NotificationPresenter
    /// Cambia al cerrar la sesión: lo que estuviera en curso ya no puede tocar la lista.
    @ObservationIgnored private var generation = 0
    /// Cambia con cada modificación local: una consulta anterior a ella traería datos viejos.
    @ObservationIgnored private var revision = 0

    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        presenter: NotificationPresenter? = nil
    ) {
        self.supabaseRepository = supabaseRepository
        self.presenter = presenter ?? .shared
    }

    public func refresh() async throws {
        let generation = generation
        guard let userId = await supabaseRepository.currentUserId() else { return }

        for attempt in 1...3 {
            let revision = revision
            let latest = try await supabaseRepository.getNotifications(userId: userId)
            guard generation == self.generation else { return }
            if revision == self.revision || attempt == 3 {
                notifications = latest
                return
            }
        }
    }

    public func markAsRead(id: String) async throws {
        let id = id.lowercased()
        let current = notifications.first { $0.id == id }
        if current?.isRead != true {
            try await change {
                self.setRead([id], true)
            } undo: {
                self.setRead([id], false)
            } save: {
                await self.presenter.cancel(notificationId: id)
                try await self.supabaseRepository.markAsRead(notificationId: id)
            }
        } else {
            await presenter.cancel(notificationId: id)
        }
    }

    public func markChatAsRead(chatId: String) async throws {
        let chatId = chatId.lowercased()
        await presenter.cancelChat(chatId)
        guard let userId = await supabaseRepository.currentUserId() else { return }

        let unread = unreadIds { $0.targetParams?["chat_id"]?.lowercased() == chatId }
        try await change {
            self.setRead(unread, true)
        } undo: {
            self.setRead(unread, false)
        } save: {
            try await self.supabaseRepository.markChatNotificationsAsRead(userId: userId, chatId: chatId)
        }
    }

    public func markAllAsRead() async throws {
        guard let userId = await supabaseRepository.currentUserId() else { return }
        presenter.cancelAll()

        let unread = unreadIds { _ in true }
        try await change {
            self.setRead(unread, true)
        } undo: {
            self.setRead(unread, false)
        } save: {
            try await self.supabaseRepository.markAllAsRead(userId: userId)
        }
    }

    public func delete(id: String) async throws {
        let id = id.lowercased()
        let removed = notifications.first { $0.id == id }
        try await change {
            self.notifications.removeAll { $0.id == id }
        } undo: {
            if let removed { self.insert(removed) }
        } save: {
            await self.presenter.cancel(notificationId: id)
            try await self.supabaseRepository.deleteNotification(id: id)
        }
    }

    public func onReceived(_ notification: Notification) {
        revision += 1
        insert(notification)
    }

    public func clear() {
        generation += 1
        revision += 1
        notifications = []
    }

    // MARK: - Cambios locales

    private func change(
        _ apply: () -> Void,
        undo: () -> Void,
        save: () async throws -> Void
    ) async throws {
        let generation = generation
        revision += 1
        apply()
        defer { revision += 1 }
        do {
            try await save()
        } catch {
            if generation == self.generation { undo() }
            throw error
        }
    }

    private func insert(_ notification: Notification) {
        guard !notifications.contains(where: { $0.id == notification.id }) else { return }
        notifications.append(notification)
        // Sin fecha es que acaba de llegar
        func date(_ item: Notification) -> Date { item.createdAt.serverDate ?? .distantFuture }
        notifications.sort { date($0) > date($1) }
    }

    private func unreadIds(where matches: (Notification) -> Bool) -> Set<String> {
        Set(notifications.filter { !$0.isRead && matches($0) }.map(\.id))
    }

    private func setRead(_ ids: Set<String>, _ isRead: Bool) {
        for index in notifications.indices where ids.contains(notifications[index].id) {
            notifications[index].isRead = isRead
        }
    }
}
