//
//  NotificationRepositoryTests.swift
//  TrustedRoomieTests
//

import Testing
@testable import TrustedRoomie

@MainActor
struct NotificationRepositoryTests {
    private let server = FakeSupabaseRepository()
    private let center = FakeNotificationCenter()
    private let repository: NotificationRepositoryImpl

    init() {
        repository = NotificationRepositoryImpl(
            supabaseRepository: server,
            presenter: NotificationPresenter(center: center)
        )
    }

    private func load(_ items: [TrustedRoomie.Notification]) async throws {
        server.inbox = items
        try await repository.refresh()
    }

    @Test("Un aviso repetido no se duplica y el más reciente va primero")
    func insertsOnce() async throws {
        try await load([makeNotification("a", minute: 1)])
        repository.onReceived(makeNotification("b", minute: 2))
        repository.onReceived(makeNotification("b", minute: 2))
        #expect(repository.notifications.map(\.id) == ["b", "a"])
        #expect(repository.unreadCount == 2)
    }

    @Test("Los filtros separan los no leídos, los pagos y el resto")
    func filters() async throws {
        try await load([makeNotification("pago", isRead: true), makeNotification("chat", chatId: "c")])
        let vm = NotificationsViewModel(repository: repository)
        #expect(vm.notifications(.all).count == 2)
        #expect(vm.notifications(.unread).map(\.id) == ["chat"])
        #expect(vm.notifications(.payments).map(\.id) == ["pago"])
        #expect(vm.notifications(.house).map(\.id) == ["chat"])
    }

    @Test("Marca como leído y retira el aviso del sistema")
    func marksAsRead() async throws {
        try await load([makeNotification("a"), makeNotification("b")])
        center.items = [
            DeliveredNotification(requestId: "r1", message: PushMessage(makeNotification("a"))),
            DeliveredNotification(requestId: "r2", message: PushMessage(makeNotification("b")))
        ]
        try await repository.markAsRead(id: "A")
        #expect(repository.unreadCount == 1)
        #expect(center.items.map(\.requestId) == ["r2"])
        #expect(server.calls == ["read a"])
    }

    @Test("Con la app cerrada marca un aviso que no está en la bandeja")
    func marksUnknown() async throws {
        try await repository.markAsRead(id: "x")
        #expect(server.calls == ["read x"])
    }

    @Test("Si Supabase falla, cada cambio se deshace")
    func undoesOnFailure() async throws {
        let original = [makeNotification("b", chatId: "c", minute: 2), makeNotification("a", isRead: true, minute: 1)]
        try await load(original)
        server.fails = true

        await #expect(throws: FakeSupabaseRepository.Failure.self) { try await repository.markAsRead(id: "b") }
        #expect(repository.notifications == original)
        await #expect(throws: FakeSupabaseRepository.Failure.self) { try await repository.markAllAsRead() }
        #expect(repository.notifications == original)
        await #expect(throws: FakeSupabaseRepository.Failure.self) { try await repository.markChatAsRead(chatId: "c") }
        #expect(repository.notifications == original)
        await #expect(throws: FakeSupabaseRepository.Failure.self) { try await repository.delete(id: "a") }
        #expect(repository.notifications == original)
    }

    @Test("Marcar un chat solo afecta a sus avisos")
    func marksChat() async throws {
        try await load([makeNotification("a", chatId: "c1"), makeNotification("b", chatId: "c2")])
        try await repository.markChatAsRead(chatId: "C1")
        #expect(repository.notifications.filter(\.isRead).map(\.id) == ["a"])
    }

    @Test("Un aviso que llega durante la carga no se pierde")
    func refreshKeepsReceived() async throws {
        let new = makeNotification("new", minute: 5)
        server.inbox = [makeNotification("a")]
        server.whileLoadingInbox = { [server, repository] in
            server.whileLoadingInbox = nil
            server.inbox.insert(new, at: 0)
            repository.onReceived(new)
        }
        try await repository.refresh()
        #expect(repository.notifications.map(\.id) == ["new", "a"])
    }

    @Test("Una respuesta que llega tras cerrar sesión se descarta")
    func refreshIgnoredAfterClear() async throws {
        server.inbox = [makeNotification("a")]
        server.whileLoadingInbox = { [repository] in repository.clear() }
        try await repository.refresh()
        #expect(repository.notifications.isEmpty)
    }

    @Test("Un fallo tras cerrar sesión no devuelve avisos a la bandeja")
    func undoIgnoredAfterClear() async throws {
        try await load([makeNotification("a")])
        server.fails = true
        server.whileSaving = { [repository] in repository.clear() }
        try? await repository.delete(id: "a")
        #expect(repository.notifications.isEmpty)
    }
}
