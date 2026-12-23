//
//  NotificationSessionSync.swift
//  TrustedRoomie
//

import Foundation

/// Al entrar registra el dispositivo y carga la bandeja; al salir lo limpia todo.
@MainActor
public final class NotificationSessionSync {
    public static let shared = NotificationSessionSync()

    private let authRepository: any AuthRepository
    private let tokenManager: PushTokenManager
    private let repository: any NotificationRepository
    private let presenter: NotificationPresenter
    private let activeChat: ActiveChat
    private let router: NotificationRouter
    private let inAppNotifier: InAppNotifier

    private var userId: String?
    private let observation = TaskHolder()
    private let work = TaskHolder()

    public init(
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        tokenManager: PushTokenManager? = nil,
        repository: (any NotificationRepository)? = nil,
        presenter: NotificationPresenter? = nil,
        activeChat: ActiveChat? = nil,
        router: NotificationRouter? = nil,
        inAppNotifier: InAppNotifier? = nil
    ) {
        self.authRepository = authRepository
        self.tokenManager = tokenManager ?? .shared
        self.repository = repository ?? NotificationRepositoryImpl.shared
        self.presenter = presenter ?? .shared
        self.activeChat = activeChat ?? .shared
        self.router = router ?? .shared
        self.inAppNotifier = inAppNotifier ?? .shared
    }

    /// Observa la sesión mientras viva el proceso. Solo la primera llamada tiene efecto.
    public func start() {
        guard observation.task == nil else { return }
        observation.task = Task {
            for await session in authRepository.session { apply(session) }
        }
    }

    func apply(_ session: UserSession) {
        switch session {
        case .loading, .error:
            break // Pasajeros: no significan que el usuario haya salido
        case .authenticated(let id, _, _):
            let id = id.lowercased()
            guard id != userId else { return }
            if userId != nil { cleanUp() }
            userId = id
            startWork {
                await self.tokenManager.onSignedIn(userId: id)
            }
            Task { await refresh() }
        case .guest, .anonymous:
            // Al arrancar sin red y con la sesión caducada también llega `guest`. No es una salida:
            // solo se limpia si antes había un usuario.
            guard userId != nil else { return }
            userId = nil
            router.clear()
            cleanUp()
            startWork { await self.tokenManager.onSignedOut() }
        }
    }

    /// Al volver a primer plano: iOS no ejecuta la app cuando llega un aviso en segundo plano.
    public func onForeground() async {
        guard userId != nil else { return }
        await refresh()
        await tokenManager.retryIfNeeded()
    }

    private func cleanUp() {
        repository.clear()
        presenter.cancelAll()
        activeChat.clear()
        inAppNotifier.dismiss()
    }

    /// En orden: un registro no debe adelantarse a la baja anterior.
    private func startWork(_ action: @escaping @MainActor () async -> Void) {
        let previous = work.task
        work.task = Task {
            await previous?.value
            await action()
        }
    }

    private func refresh() async {
        do {
            try await repository.refresh()
        } catch {
            e("NotificationSessionSync -> refresh", error: error)
        }
    }
}
