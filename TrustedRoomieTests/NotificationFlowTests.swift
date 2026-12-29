//
//  NotificationFlowTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

/// Aviso recibido, tocado y sesión que cambia, sin interfaz.
@MainActor
struct NotificationFlowTests {
    private let server = FakeSupabaseRepository()
    private let center = FakeNotificationCenter()
    private let notifier = InAppNotifier()
    private let router = NotificationRouter()
    private let activeChat = ActiveChat(isAppActive: { true })
    private let session = UserSessionManager(
        authRepository: FakeAuthRepository(),
        supabaseRepository: FakeSupabaseRepository()
    )
    private let navigation = NavigationRouter()
    private let repository: NotificationRepositoryImpl
    private let handler: PushHandler
    private let host: NotificationHostViewModel

    init() {
        repository = NotificationRepositoryImpl(
            supabaseRepository: server,
            presenter: NotificationPresenter(center: center)
        )
        handler = PushHandler(
            repository: repository,
            inAppNotifier: notifier,
            activeChat: activeChat,
            currentUserId: { "user-1" }
        )
        host = NotificationHostViewModel(
            router: router,
            repository: repository,
            sessionManager: session,
            activeChat: activeChat,
            notifier: notifier
        )
        notifier.isBannerVisible = { true }
    }

    private func signIn(role: UserRole = .tenant, createdAt: String = "2026-12-01T00:00:00+00:00") {
        session.updateLocalUser(User(id: "USER-1", role: role, createdAt: createdAt))
    }

    private func open(_ message: PushMessage) throws {
        host.open(message)
        host.handle(try #require(host.openRequest), navigation: navigation)
    }

    private func chat(_ id: String, notification: String = "n") -> PushMessage {
        PushMessage(makeNotification(notification, chatId: id))
    }

    // MARK: - Recepción

    @Test("Con la app abierta: banner propio, bandeja y Centro de notificaciones")
    func showsBanner() async {
        #expect(await handler.handle(chat("c")) == [.list])
        #expect(notifier.banner?.message == chat("c"))
        #expect(repository.unreadCount == 1)
    }

    @Test("Si el banner no se puede ver, avisa el sistema")
    func fallsBackToSystem() async {
        notifier.isBannerVisible = { false }
        #expect(await handler.handle(chat("c")) == [.banner, .list, .sound])
    }

    @Test("En la misma conversación no se muestra y queda leído")
    func silentInActiveChat() async {
        activeChat.enter("C")
        #expect(await handler.handle(chat("c")) == [])
        #expect(notifier.banner == nil)
        #expect(await eventually { server.calls == ["read n"] })
        #expect(repository.unreadCount == 0)
    }

    @Test("Se descartan los avisos de otra cuenta y los que no traen texto")
    func discards() async {
        var other = chat("c")
        other.userId = "user-2"
        #expect(await handler.handle(other) == [])
        #expect(await handler.handle(PushMessage(notificationId: "a", userId: "user-1")) == [])
        #expect(repository.notifications.isEmpty)
        #expect(notifier.banner == nil)
    }

    // MARK: - Conversación activa

    @Test("Salir de un chat no borra el que se abrió después")
    func activeChatOrder() {
        activeChat.enter("a")
        activeChat.enter("b")
        activeChat.leave("a")
        #expect(activeChat.shows(chat("b")))
        activeChat.leave("B")
        #expect(!activeChat.shows(chat("b")))
    }

    @Test("Con la app inactiva el chat no cuenta como a la vista")
    func activeChatInactive() {
        let hidden = ActiveChat(isAppActive: { false })
        hidden.enter("a")
        #expect(!hidden.shows(chat("a")))
    }

    // MARK: - Toque

    @Test("Espera a que haya sesión y datos reales del usuario")
    func waitsForUser() {
        router.open(chat("c"))
        #expect(host.openRequest == nil)
        signIn(createdAt: "") // Usuario de reserva
        #expect(host.openRequest == nil)
        signIn()
        #expect(host.openRequest?.destination == .screen(.Messages(chatId: "c")))
    }

    @Test("Abre la conversación una vez, cierra el sheet y la marca como leída")
    func opensChat() async throws {
        signIn()
        navigation.presentBottomSheet(.logout(userEmail: ""))
        try open(chat("c"))
        try open(chat("c"))
        #expect(navigation.path.count == 1)
        #expect(!navigation.isBottomSheetPresented)
        #expect(router.pending == nil)
        #expect(await eventually { server.calls.contains("read n") })
    }

    @Test("Otra conversación reemplaza a la que está a la vista")
    func replacesChat() throws {
        signIn()
        try open(chat("a"))
        activeChat.enter("a")
        try open(chat("b"))
        #expect(navigation.path.count == 1)
        #expect(navigation.isOnTop(HomeRoute.Messages(chatId: "b")))
    }

    @Test("Una pestaña vuelve a la raíz y solo la recibe su rol")
    func opensTab() throws {
        signIn()
        navigation.navigate(to: HomeRoute.Chats)
        try open(PushMessage(kind: .pay, title: "Pago"))
        #expect(navigation.path.isEmpty)
        #expect(router.takeRequestedTab(for: .registered) == nil)
        let request = try #require(router.takeRequestedTab(for: .tenant))
        #expect(request.index == HomeTabsTenantLeaseholder.payments.id && request.section == .services)
        #expect(router.takeRequestedTab(for: .tenant) == nil)

        try open(PushMessage(kind: .incident, title: "Fuga"))
        #expect(router.takeRequestedTab(for: .tenant)?.section == .incidents)
    }

    @Test("Un aviso de otra cuenta no navega ni se marca")
    func discardsOther() async throws {
        signIn()
        var other = chat("c")
        other.userId = "user-2"
        try open(other)
        #expect(navigation.path.isEmpty)
        #expect(router.pending == nil)
        try await Task.sleep(for: .milliseconds(50))
        #expect(server.calls.isEmpty)
    }

    // MARK: - Sesión

    @Test("Al salir se vacía todo; los estados pasajeros no cuentan como salida")
    func sessionSync() async throws {
        let defaults = try #require(UserDefaults(suiteName: "sync-tests-\(UUID().uuidString)"))
        let messaging = FakeMessaging()
        let sync = NotificationSessionSync(
            authRepository: FakeAuthRepository(),
            tokenManager: PushTokenManager(messaging: messaging, repository: server, defaults: defaults),
            repository: repository,
            presenter: NotificationPresenter(center: center),
            activeChat: activeChat,
            router: router,
            inAppNotifier: notifier
        )
        server.inbox = [makeNotification("a")]
        router.open(chat("frío"))
        sync.apply(.guest) // Arranque sin red: el toque pendiente se conserva
        #expect(router.pending != nil)

        sync.apply(.authenticated(userId: "USER-1", email: nil, userData: User()))
        #expect(await eventually { repository.unreadCount == 1 && messaging.calls == ["register"] })
        center.items = [DeliveredNotification(requestId: "r", message: chat("c"))]
        activeChat.enter("c")
        _ = notifier.show(chat("c"))

        sync.apply(.loading)
        sync.apply(.error(message: "sin red"))
        #expect(repository.unreadCount == 1)

        sync.apply(.guest)
        #expect(repository.notifications.isEmpty)
        #expect(center.items.isEmpty)
        #expect(activeChat.chatId == nil)
        #expect(router.pending == nil)
        #expect(notifier.banner == nil)
        #expect(await eventually { messaging.calls == ["register", "unregister"] })
    }

    // MARK: - Ajustes

    @Test("Los interruptores guardan el cambio y vuelven atrás si falla")
    func settings() async {
        let settings = NotificationSettingsViewModel(repository: server, sessionManager: session)
        #expect(!settings.canEdit)
        signIn()
        settings.setPush(false)
        #expect(!settings.pushEnabled)
        #expect(await eventually { settings.canEdit })
        #expect(server.calls == ["preferences false true"])
        #expect(session.currentUser?.pushNotificationsEnabled == false)

        server.fails = true
        settings.setPush(true)
        #expect(settings.pushEnabled)
        #expect(await eventually { settings.canEdit })
        #expect(!settings.pushEnabled)
        #expect(settings.errorMessage != nil)
    }
}
