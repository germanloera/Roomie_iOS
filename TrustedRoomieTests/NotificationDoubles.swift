//
//  NotificationDoubles.swift
//  TrustedRoomieTests
//

import Combine
import Foundation
import UserNotifications
@testable import TrustedRoomie

@MainActor
final class FakeNotificationCenter: NotificationCenterClient {
    var items: [DeliveredNotification] = []

    func setCategories(_ categories: Set<UNNotificationCategory>) {}
    func delivered() async -> [DeliveredNotification] { items }
    func removeDelivered(requestIds: [String]) { items.removeAll { requestIds.contains($0.requestId) } }
    func removeAllDelivered() { items = [] }
}

@MainActor
final class FakeMessaging: PushMessagingClient {
    var isAvailable = true
    /// Simula que Firebase no responde nunca.
    var hangs = false
    private(set) var calls: [String] = []

    func register() async throws { calls.append("register") }
    func unregister() async throws {
        calls.append("unregister")
        if hangs { await neverReturns() }
    }
}

/// Sesión que las pruebas controlan a mano.
final class FakeAuthRepository: AuthRepository, @unchecked Sendable {
    /// Con nil, la sesión nunca emite.
    var current: UserSession?
    var session: AsyncStream<UserSession> {
        AsyncStream { continuation in
            self.continuation = continuation
            if let current { continuation.yield(current) }
        }
    }
    private var continuation: AsyncStream<UserSession>.Continuation?
    func send(_ session: UserSession) {
        current = session
        continuation?.yield(session)
    }
    var sessionPublisher: AnyPublisher<UserSession, Never> { Empty().eraseToAnyPublisher() }

    func signUp(email: String, password: String, name: String) async -> AuthResult { .success }
    func signIn(email: String, password: String) async -> AuthResult { answer("signIn \(email)") }
    func changePassword(current: String, new: String) async -> AuthResult { answer("changePassword") }
    func sendRecoveryCode(email: String) async -> AuthResult { answer("sendRecoveryCode \(email)") }
    func resetPassword(email: String, code: String, newPassword: String) async -> AuthResult {
        answer("resetPassword \(email) \(code)")
    }
    var result = AuthResult.success
    private(set) var calls: [String] = []
    private func answer(_ call: String) -> AuthResult {
        calls.append(call)
        return result
    }
    private(set) var refreshes = 0
    var refreshedUser = User()
    func refreshSessionUser() async throws -> User {
        refreshes += 1
        return refreshedUser
    }
    var signOutFails = false
    var onSignOut: (() -> Void)?
    func signOut() async throws {
        calls.append("signOut")
        onSignOut?()
        if signOutFails { throw URLError(.notConnectedToInternet) }
    }
}

/// No atiende la cancelación, como un callback que nunca llega.
func neverReturns() async {
    await withUnsafeContinuation { (_: UnsafeContinuation<Void, Never>) in }
}

/// Espera a que se cumpla la condición, como mucho dos segundos.
@MainActor
func eventually(_ condition: () -> Bool) async -> Bool {
    for _ in 0..<200 {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return condition()
}

@MainActor
func makeNotification(
    _ id: String,
    chatId: String? = nil,
    isRead: Bool = false,
    minute: Int = 0
) -> TrustedRoomie.Notification {
    TrustedRoomie.Notification(
        id: id,
        userId: "user-1",
        kind: chatId == nil ? .pay : .chat,
        title: "Título",
        isRead: isRead,
        targetScreen: chatId == nil ? nil : "chat",
        targetParams: chatId.map { ["chat_id": $0] },
        createdAt: String(format: "2026-12-22T10:%02d:00+00:00", minute)
    )
}
