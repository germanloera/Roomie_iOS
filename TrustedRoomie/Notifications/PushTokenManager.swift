//
//  PushTokenManager.swift
//  TrustedRoomie
//

import Foundation
import FirebaseCore
import FirebaseMessaging

/// Lo que se usa de `Messaging`.
@MainActor
public protocol PushMessagingClient {
    /// False si la app se compiló sin GoogleService-Info.plist.
    var isAvailable: Bool { get }
    /// El FID llega después por `messaging(_:didReceiveRegistration:)`.
    func register() async throws
    func unregister() async throws
}

public struct FirebaseMessagingClient: PushMessagingClient {
    public init() {}

    public var isAvailable: Bool { FirebaseApp.app() != nil }

    public func register() async throws {
        try await Messaging.messaging().register()
    }

    public func unregister() async throws {
        try await Messaging.messaging().unregister()
    }
}

/// Lo que necesita `AuthRepositoryImpl` para cerrar la sesión.
@MainActor
public protocol PushDeviceRegistering: Sendable {
    func unregister() async
    func onSignedIn(userId: String) async
}

/// Mantiene en Supabase la relación entre este dispositivo y el usuario en sesión.
/// El dispositivo se identifica con su Firebase Installation ID (FID).
@MainActor
public final class PushTokenManager: PushDeviceRegistering {
    public static let shared = PushTokenManager()

    private static let stepTimeout: Duration = .seconds(3)
    private static let installationIdKey = "push.installation_id"

    private struct Registration: Equatable {
        let installationId: String
        let userId: String
    }

    private let messaging: any PushMessagingClient
    private let repository: any SupabaseRepositoryProtocol
    private let defaults: UserDefaults

    private var userId: String?
    /// Lo último que se guardó en Supabase desde que arrancó la app.
    private var saved: Registration?

    /// Se conserva entre arranques: sin él no se podría eliminar el dispositivo al salir
    /// antes de que Firebase lo entregue de nuevo.
    private var installationId: String? {
        get { defaults.string(forKey: Self.installationIdKey) }
        set { defaults.set(newValue, forKey: Self.installationIdKey) }
    }

    public init(
        messaging: (any PushMessagingClient)? = nil,
        repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        defaults: UserDefaults = .standard
    ) {
        self.messaging = messaging ?? FirebaseMessagingClient()
        self.repository = repository
        self.defaults = defaults
    }

    /// Hay sesión. Si aún no hay FID, se guardará cuando llegue.
    public func onSignedIn(userId: String) async {
        self.userId = userId.lowercased()
        guard messaging.isAvailable else { return }
        await saveDevice()
        await safely("register") { try await self.messaging.register() }
    }

    /// Firebase confirmó o cambió el FID. Sin sesión solo se recuerda.
    public func onRegistered(installationId: String?) async {
        guard let installationId, !installationId.isEmpty else { return }
        self.installationId = installationId
        await saveDevice()
    }

    /// Reintenta lo que haya fallado, por ejemplo por falta de red.
    public func retryIfNeeded() async {
        guard let userId, saved == nil else { return }
        await onSignedIn(userId: userId)
    }

    /// Desvincula el dispositivo. Llamar antes de cerrar la sesión: después ya no hay permiso.
    /// Cada paso tiene su propio límite: si Supabase no responde, darse de baja en Firebase
    /// detiene los avisos.
    public func unregister() async {
        let installationId = installationId
        forgetDevice()
        guard messaging.isAvailable else { return }

        if let installationId {
            await safely("unregister_device_token") {
                try await withTimeout(Self.stepTimeout) { [repository] in
                    try await repository.unregisterDeviceToken(installationId)
                }
            }
        }
        await safely("unregister") {
            try await withTimeout(Self.stepTimeout) { [messaging] in try await messaging.unregister() }
        }
    }

    /// La sesión terminó. Si no pasó por `unregister` (por ejemplo, caducó), al menos se detienen
    /// los avisos en Firebase.
    public func onSignedOut() async {
        guard userId != nil else { return }
        forgetDevice()
        guard messaging.isAvailable else { return }
        await safely("unregister") { try await self.messaging.unregister() }
    }

    private func forgetDevice() {
        userId = nil
        saved = nil
        // Tras darse de baja hay que esperar a que Firebase vuelva a confirmar el FID.
        installationId = nil
    }

    private func saveDevice() async {
        guard let installationId, let userId else { return }
        let registration = Registration(installationId: installationId, userId: userId)
        guard registration != saved else { return }
        await safely("register_device_token") {
            try await self.repository.registerDeviceToken(installationId)
            // La sesión pudo cerrarse mientras tanto
            if self.userId == userId { self.saved = registration }
        }
    }

    /// Un fallo del push nunca debe impedir iniciar o cerrar sesión.
    private func safely(_ step: String, _ action: () async throws -> Void) async {
        do {
            try await action()
        } catch {
            e("PushTokenManager -> \(step)", error: error)
        }
    }
}
