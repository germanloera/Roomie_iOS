//
//  AuthRepositoryImpl.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation
@preconcurrency import Combine
import Supabase

nonisolated private final class CancellableHolder: @unchecked Sendable {
    var cancellable: AnyCancellable?
    nonisolated init(_ cancellable: AnyCancellable? = nil) {
        self.cancellable = cancellable
    }
    nonisolated func cancel() {
        cancellable?.cancel()
        cancellable = nil
    }
}

/// Implementación de AuthRepository utilizando supabase.auth.
nonisolated public final class AuthRepositoryImpl: AuthRepository, @unchecked Sendable {
    nonisolated public static let shared = AuthRepositoryImpl()

    private let supabase: SupabaseProvider
    private let repo: SupabaseRepository
    private let persistence: any PersistenceRepositoryProtocol
    /// Nil: usa `PushTokenManager.shared`, que solo existe en el hilo principal.
    private let pushDevice: (any PushDeviceRegistering)?

    private let sessionSubject = CurrentValueSubject<UserSession, Never>(.loading)
    private var observationTask: Task<Void, Never>?

    public var sessionPublisher: AnyPublisher<UserSession, Never> {
        sessionSubject.eraseToAnyPublisher()
    }

    public var session: AsyncStream<UserSession> {
        AsyncStream { continuation in
            let holder = CancellableHolder()
            holder.cancellable = self.sessionSubject.sink { value in
                continuation.yield(value)
            }
            continuation.onTermination = { _ in
                holder.cancel()
            }
        }
    }

    public init(
        supabase: SupabaseProvider = .shared,
        repo: SupabaseRepository = .shared,
        persistence: any PersistenceRepositoryProtocol = PersistenceRepository.shared,
        pushDevice: (any PushDeviceRegistering)? = nil
    ) {
        self.supabase = supabase
        self.repo = repo
        self.persistence = persistence
        self.pushDevice = pushDevice
        startObservingSession()
    }

    private func startObservingSession() {
        observationTask = Task { [weak self] in
            guard let self else { return }
            self.sessionSubject.send(.loading)

            let client = await self.supabase.awaitClient()

            for await (_, session) in client.auth.authStateChanges {
                guard let session else {
                    self.sessionSubject.send(.guest)
                    continue
                }

                let user = session.user
                if user.isAnonymous {
                    self.sessionSubject.send(.anonymous(userId: user.id.uuidString))
                } else {
                    // Solo al entrar: al renovar el token se conserva la sesión que ya se mostraba.
                    if case .authenticated = self.sessionSubject.value {} else {
                        self.sessionSubject.send(.loading)
                    }
                    do {
                        let currentUser = try await self.repo.getCurrentUserData()
                        self.sessionSubject.send(.authenticated(
                            userId: user.id.uuidString,
                            email: user.email,
                            userData: currentUser
                        ))
                    } catch {
                        await MainActor.run {
                            e("AuthRepositoryImpl -> getCurrentUserData", error: error)
                        }
                        let fallbackUser = User(
                            id: user.id.uuidString,
                            email: user.email ?? ""
                        )
                        self.sessionSubject.send(.authenticated(
                            userId: user.id.uuidString,
                            email: user.email,
                            userData: fallbackUser
                        ))
                    }
                }
            }
        }
    }

    public func signUp(
        email: String,
        password: String,
        name: String
    ) async -> AuthResult {
        
        var result : AuthResult = .error(message: "")
        do {
            let client = await supabase.awaitClient()
            _ = try await client.auth.signUp(
                email: email,
                password: password,
                data: [
                    "app": .string("roomies"),
                    "name": .string(name)
                ]
            )
            
            return .success
        } catch is CancellationError {
           
            result = .error(message: String(localized: "error.cancelled"))
        } catch {
            e(error)
            result = .error(message: error.authMessage())
        }
        
        return result
    }

    public func signIn(
        email: String,
        password: String
    ) async -> AuthResult {
        do {
            let client = await supabase.awaitClient()
            _ = try await client.auth.signIn(
                email: email,
                password: password
            )
            return .success
        } catch is CancellationError {
            return .error(message: String(localized: "error.cancelled"))
        } catch {
            return .error(message: error.authMessage())
        }
    }

    public func changePassword(current: String, new: String) async -> AuthResult {
        do {
            let client = await supabase.awaitClient()
            guard let email = client.auth.currentUser?.email else { throw AuthError.sessionMissing }
            // `update` no revisa la contraseña anterior: se comprueba iniciando sesión.
            _ = try await client.auth.signIn(email: email, password: current)
            _ = try await client.auth.update(user: UserAttributes(password: new))
            return .success
        } catch {
            return .error(message: error.authMessage(invalidCredentials: "auth.error.wrong_current_password"))
        }
    }

    public func sendRecoveryCode(email: String) async -> AuthResult {
        do {
            try await supabase.awaitClient().auth.resetPasswordForEmail(email)
            return .success
        } catch {
            return .error(message: error.authMessage())
        }
    }

    public func resetPassword(email: String, code: String, newPassword: String) async -> AuthResult {
        do {
            let client = await supabase.awaitClient()
            // El código sirve una sola vez: si ya se aceptó y falló la contraseña, no se vuelve a pedir.
            if client.auth.currentUser?.email?.lowercased() != email {
                _ = try await client.auth.verifyOTP(email: email, token: code, type: .recovery)
            }
            _ = try await client.auth.update(user: UserAttributes(password: newPassword))
            return .success
        } catch {
            return .error(message: error.authMessage())
        }
    }

    public func refreshSessionUser() async throws -> User {
        let user = try await repo.getCurrentUserData()

        // Auth entrega el UUID en mayúsculas y la base de datos en minúsculas.
        if case .authenticated(let userId, let email, _) = sessionSubject.value,
           user.id?.caseInsensitiveCompare(userId) == .orderedSame {
            sessionSubject.send(.authenticated(userId: userId, email: email, userData: user))
        }
        return user
    }

    public func signOut() async throws {
        let client = await supabase.awaitClient()
        let device = await resolvePushDevice()
        // Antes de cerrar la sesión: después ya no hay permiso para eliminar el dispositivo.
        await device.unregister()
        do {
            // `.local`: cierra solo este dispositivo; el valor por defecto (`.global`) los cierra todos.
            try await client.auth.signOut(scope: .local)
            try await persistence.clearAll()
        } catch {
            // Siempre limpiamos la persistencia local aunque falle el signOut remoto;
            // si la sesión permanece abierta, la próxima consulta recargará desde BD.
            try? await persistence.clearAll()
            // La sesión sigue abierta: el dispositivo debe seguir recibiendo avisos.
            if let user = client.auth.currentUser, !user.isAnonymous {
                await device.onSignedIn(userId: user.id.uuidString)
            }
            throw error
        }
    }

    private func resolvePushDevice() async -> any PushDeviceRegistering {
        if let pushDevice { return pushDevice }
        return await MainActor.run { PushTokenManager.shared }
    }

    deinit {
        observationTask?.cancel()
    }
}
