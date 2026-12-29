//
//  NotificationsViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation
import SwiftUI

/// Bandeja de notificaciones. Los datos viven en `NotificationRepository`.
/// Equivalente en SwiftUI a `NotificationsViewModel` de Jetpack Compose (`ui.vm`).
public enum NotificationFilter: CaseIterable, Sendable {
    case all, unread, payments, house

    var label: LocalizedStringKey {
        switch self {
        case .all: "notifications.filter.all"
        case .unread: "notifications.unread"
        case .payments: "notifications.filter.payments"
        case .house: "notifications.filter.house"
        }
    }
}

@Observable
@MainActor
public final class NotificationsViewModel {
    private let repository: any NotificationRepository
    private let router: NotificationRouter

    public private(set) var isLoading = false
    public private(set) var loadFailed = false
    public var errorMessage: String?

    public var notifications: [Notification] { repository.notifications }
    public var unreadCount: Int { repository.unreadCount }

    public init(
        repository: (any NotificationRepository)? = nil,
        router: NotificationRouter? = nil
    ) {
        self.repository = repository ?? NotificationRepositoryImpl.shared
        self.router = router ?? .shared
    }

    public func notifications(_ filter: NotificationFilter) -> [Notification] {
        notifications.filter { item in
            let isPayment = item.kind == .pay || item.kind == .cost
            return switch filter {
            case .all: true
            case .unread: !item.isRead
            case .payments: isPayment
            case .house: !isPayment
            }
        }
    }

    public func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await repository.refresh()
            loadFailed = false
        } catch {
            // Al salir de la pantalla se cancela la carga
            guard !Task.isCancelled else { return }
            e("NotificationsViewModel -> load", error: error)
            loadFailed = true
        }
    }

    /// Abre su destino. `NotificationHost` se encarga de navegar y marcarla como leída.
    public func open(_ notification: Notification) {
        router.open(PushMessage(notification))
    }

    public func markAsRead(id: String) {
        perform { try await self.repository.markAsRead(id: id) }
    }

    public func markAllAsRead() {
        perform { try await self.repository.markAllAsRead() }
    }

    public func delete(id: String) {
        perform { try await self.repository.delete(id: id) }
    }

    /// El repositorio ya deshizo el cambio si falló.
    private func perform(_ action: @escaping @MainActor () async throws -> Void) {
        Task {
            do {
                try await action()
            } catch {
                e("NotificationsViewModel", error: error)
                errorMessage = L10n.string("notifications.error.update")
            }
        }
    }
}
