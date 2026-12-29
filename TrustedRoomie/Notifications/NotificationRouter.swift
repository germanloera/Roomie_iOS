//
//  NotificationRouter.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Punto de entrada único para abrir un aviso, venga del sistema, del banner o de la bandeja.
/// Lo guarda hasta que la app pueda navegar: al arrancar en frío aún no hay sesión.
/// No confundir con `NavigationRouter`, que es la pila de pantallas.
@Observable
@MainActor
public final class NotificationRouter {
    public static let shared = NotificationRouter()

    /// El índice de una pestaña significa otra cosa en cada rol, por eso van juntos.
    public struct TabRequest: Equatable {
        public let index: Int
        public let role: UserRole
        public let section: PaymentsDestination
    }

    public private(set) var pending: PushMessage?
    public private(set) var requestedTab: TabRequest?

    public init() {}

    public func open(_ message: PushMessage) {
        pending = message
    }

    /// No hace nada si mientras tanto se tocó otro aviso.
    public func onOpened(_ message: PushMessage) {
        if pending == message { pending = nil }
    }

    public func requestTab(_ index: Int, role: UserRole, section: PaymentsDestination) {
        requestedTab = TabRequest(index: index, role: role, section: section)
    }

    /// Entrega la pestaña pedida una sola vez, y solo si es para ese rol.
    public func takeRequestedTab(for role: UserRole) -> TabRequest? {
        guard let requestedTab, requestedTab.role == role else { return nil }
        self.requestedTab = nil
        return requestedTab
    }

    public func clear() {
        pending = nil
        requestedTab = nil
    }
}
