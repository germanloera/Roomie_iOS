//
//  NotificationHostViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Une los avisos con la interfaz: qué banner mostrar y a dónde navegar.
/// Equivalente en SwiftUI a `NotificationHostViewModel` de Jetpack Compose (`ui.vm`).
@Observable
@MainActor
public final class NotificationHostViewModel {

    public struct OpenRequest: Equatable {
        public let message: PushMessage
        public let role: UserRole
        /// Nil si el aviso es de otra cuenta: se descarta.
        public let destination: NotificationDestination?
    }

    private let router: NotificationRouter
    private let repository: any NotificationRepository
    private let sessionManager: UserSessionManager
    private let activeChat: ActiveChat
    public let notifier: InAppNotifier

    public init(
        router: NotificationRouter? = nil,
        repository: (any NotificationRepository)? = nil,
        sessionManager: UserSessionManager? = nil,
        activeChat: ActiveChat? = nil,
        notifier: InAppNotifier? = nil
    ) {
        self.router = router ?? .shared
        self.repository = repository ?? NotificationRepositoryImpl.shared
        self.sessionManager = sessionManager ?? .shared
        self.activeChat = activeChat ?? .shared
        self.notifier = notifier ?? .shared
    }

    /// Aviso por abrir, o nil. Espera a que haya sesión y datos del usuario.
    public var openRequest: OpenRequest? {
        guard let message = router.pending, let user = sessionManager.loadedUser, let id = user.id else { return nil }
        return OpenRequest(
            message: message,
            role: user.role,
            destination: message.isFor(userId: id) ? message.target.destination(for: user.role) : nil
        )
    }

    public func open(_ message: PushMessage) {
        notifier.dismiss()
        router.open(message)
    }

    public func handle(_ request: OpenRequest, navigation: NavigationRouter) {
        router.onOpened(request.message)
        guard let destination = request.destination else {
            i("Aviso descartado: es para otro usuario")
            return
        }

        navigation.dismissBottomSheet()
        switch destination {
        case .tab(let index, let section):
            navigation.popToRoot()
            router.requestTab(index, role: request.role, section: section)
        case .screen(let route):
            // Una conversación reemplaza a la que esté a la vista en lugar de apilarse sobre ella.
            if case .Messages(let chatId) = route,
               let current = activeChat.chatId, current != chatId,
               navigation.isOnTop(HomeRoute.Messages(chatId: current)) {
                navigation.pop()
            }
            navigation.navigateOnce(to: route)
        }
        markAsRead(request.message)
    }

    private func markAsRead(_ message: PushMessage) {
        guard let id = message.notificationId else { return }
        Task {
            do {
                try await repository.markAsRead(id: id)
            } catch {
                e("NotificationHostViewModel -> markAsRead", error: error)
            }
        }
    }
}
