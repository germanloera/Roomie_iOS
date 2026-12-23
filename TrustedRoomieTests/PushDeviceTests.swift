//
//  PushDeviceTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct PushTokenManagerTests {
    private let server = FakeSupabaseRepository()
    private let messaging = FakeMessaging()
    private let manager: PushTokenManager

    init() throws {
        let defaults = try #require(UserDefaults(suiteName: "push-tests-\(UUID().uuidString)"))
        manager = PushTokenManager(messaging: messaging, repository: server, defaults: defaults)
    }

    @Test("El FID llega antes que la sesión")
    func tokenFirst() async {
        await manager.onRegistered(installationId: "fid")
        #expect(server.calls.isEmpty)
        await manager.onSignedIn(userId: "u")
        #expect(server.calls == ["register fid"])
    }

    @Test("La sesión llega antes que el FID")
    func sessionFirst() async {
        await manager.onSignedIn(userId: "u")
        #expect(server.calls.isEmpty)
        await manager.onRegistered(installationId: "fid")
        await manager.onRegistered(installationId: "fid")
        #expect(server.calls == ["register fid"])
    }

    @Test("Un registro fallido se reintenta al volver")
    func retries() async {
        server.fails = true
        await manager.onSignedIn(userId: "u")
        await manager.onRegistered(installationId: "fid")
        server.fails = false
        await manager.retryIfNeeded()
        await manager.retryIfNeeded()
        #expect(server.calls == ["register fid", "register fid"])
    }

    @Test("Al salir elimina el dispositivo y no lo registra de nuevo sin sesión")
    func unregisters() async {
        await manager.onSignedIn(userId: "u")
        await manager.onRegistered(installationId: "fid")
        await manager.unregister()
        await manager.onRegistered(installationId: "fid")
        #expect(server.calls == ["register fid", "unregister fid"])
        #expect(messaging.calls == ["register", "unregister"])
    }

    @Test("Sin respuesta de Supabase ni de Firebase, salir tarda como mucho 3 s por paso")
    func unregisterIsBounded() async {
        await manager.onSignedIn(userId: "u")
        await manager.onRegistered(installationId: "fid")
        server.whileSaving = { await neverReturns() }
        messaging.hangs = true
        let elapsed = await ContinuousClock().measure { await manager.unregister() }
        #expect(elapsed >= .seconds(6) && elapsed < .seconds(9))
        #expect(messaging.calls.last == "unregister")
    }

    @Test("Sin Firebase no hace nada")
    func withoutFirebase() async {
        messaging.isAvailable = false
        await manager.onSignedIn(userId: "u")
        await manager.unregister()
        #expect(server.calls.isEmpty && messaging.calls.isEmpty)
    }
}

@MainActor
struct TimeoutTests {
    @Test("Devuelve el resultado o el error de la operación")
    func returns() async throws {
        #expect(try await withTimeout(.seconds(5)) { 7 } == 7)
        await #expect(throws: FakeSupabaseRepository.Failure.self) {
            try await withTimeout(.seconds(5)) { throw FakeSupabaseRepository.Failure() }
        }
    }

    @Test("Se rinde aunque la operación no atienda la cancelación")
    func givesUp() async {
        await #expect(throws: TimeoutError.self) {
            try await withTimeout(.milliseconds(50)) { await neverReturns() }
        }
    }
}
