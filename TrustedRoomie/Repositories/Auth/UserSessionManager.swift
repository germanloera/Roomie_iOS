//
//  UserSessionManager.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 12/9/26.
//

import Foundation
import Observation

/// Fuente única de verdad (Single Source of Truth) para la sesión y los datos del usuario autenticado en toda la app.
///
/// Escucha los cambios reactivos de `AuthRepository` y mantiene disponible en memoria al `User` actual
/// tanto para vistas SwiftUI (vía `@Environment(UserSessionManager.self)`) como para ViewModels.
@Observable
@MainActor
public final class UserSessionManager {
    public static let shared = UserSessionManager()

    // MARK: - Estado Reactivo

    public private(set) var session: UserSession = .loading
    public private(set) var currentUser: User?
    public private(set) var isLoading: Bool = false
    public private(set) var lastError: Error?

    // MARK: - Propiedades Derivadas

    /// Identificador del usuario en sesión (disponible cuando está autenticado o es anónimo).
    public var userId: String? {
        if let id = currentUser?.id, !id.isEmpty {
            return id
        }
        switch session {
        case .authenticated(let userId, _, _), .anonymous(let userId):
            return userId
        case .loading, .guest, .error:
            return nil
        }
    }

    /// Usuario leído de la base de datos, o nil si aún no hay sesión o solo está el de reserva
    /// que se publica cuando falla la carga.
    public var loadedUser: User? {
        guard isAuthenticated, let currentUser, !currentUser.createdAt.isEmpty else { return nil }
        return currentUser
    }

    /// Correo del usuario autenticado.
    public var email: String? {
        if let email = currentUser?.email, !email.isEmpty {
            return email
        }
        if case .authenticated(_, let email, _) = session {
            return email
        }
        return nil
    }

    /// Rol actual del usuario en la aplicación.
    public var userRole: UserRole {
        currentUser?.role ?? .new
    }

    /// Indica si existe una sesión autenticada activa.
    public var isAuthenticated: Bool {
        if case .authenticated = session {
            return true
        }
        return false
    }

    // MARK: - Dependencias

    private let authRepository: any AuthRepository
    private let supabaseRepository: any SupabaseRepositoryProtocol
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    @ObservationIgnored private var inFlightRefreshTask: Task<User, Error>?
    @ObservationIgnored private var userRevision: Int = 0

    public init(
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared
    ) {
        self.authRepository = authRepository
        self.supabaseRepository = supabaseRepository
        startObservingSession()
    }

    deinit {
        sessionTaskHolder.cancel()
        inFlightRefreshTask?.cancel()
    }

    // MARK: - Observación de Sesión

    private func startObservingSession() {
        sessionTaskHolder.cancel()
        sessionTaskHolder.task = Task { [weak self] in
            guard let self else { return }
            for await newSession in self.authRepository.session {
                if Task.isCancelled { break }
                self.applySession(newSession)
            }
        }
    }

    private func applySession(_ newSession: UserSession) {
        switch newSession {
        case .authenticated(let userId, let email, let userData):
            if let existingUser = self.currentUser,
               let existingId = existingUser.id,
               existingId.caseInsensitiveCompare(userId) == .orderedSame,
               userData.createdAt.isEmpty,
               !existingUser.createdAt.isEmpty {
                self.session = .authenticated(
                    userId: userId,
                    email: email ?? (existingUser.email.isEmpty ? nil : existingUser.email),
                    userData: existingUser
                )
            } else {
                self.session = newSession
                self.currentUser = userData
                self.userRevision += 1
            }
            self.lastError = nil
        case .guest, .anonymous:
            self.session = newSession
            self.currentUser = nil
            self.userRevision += 1
            self.lastError = nil
        case .loading:
            self.session = newSession
        case .error(let message):
            self.session = newSession
            self.currentUser = nil
            self.userRevision += 1
            self.lastError = NSError(
                domain: "UserSessionManager",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: message]
            )
        }
    }

    // MARK: - API Pública

    /// Retorna el usuario actual en memoria si ya está cargado; de lo contrario, lo consulta en Supabase.
    public func getCurrentUser(
        forceRefresh: Bool = false,
        policy: PersistencePolicy = .remoteOnly(saveLocally: true)
    ) async throws -> User {
        if !forceRefresh, let currentUser, let id = currentUser.id, !id.isEmpty {
            return currentUser
        }
        return try await refresh(policy: policy)
    }

    /// Recarga `currentUser` desde la base de datos únicamente si existe una sesión autenticada activa.
    /// Seguro para llamar al iniciar la aplicación o al regresar a primer plano sin generar errores para invitados.
    @discardableResult
    public func refreshIfAuthenticated(
        policy: PersistencePolicy = .remoteOnly(saveLocally: true)
    ) async -> User? {
        guard await supabaseRepository.hasActiveAuthenticatedSession() else {
            return nil
        }

        do {
            return try await refresh(policy: policy)
        } catch {
            return nil
        }
    }

    /// Fuerza la recarga de los datos del usuario desde `SupabaseRepository` y actualiza el estado global.
    /// Evita llamadas duplicadas si ya hay un refresco en curso.
    @discardableResult
    public func refresh(
        policy: PersistencePolicy = .remoteOnly(saveLocally: true)
    ) async throws -> User {
        if let existingTask = inFlightRefreshTask {
            return try await existingTask.value
        }

        let startRevision = userRevision
        isLoading = true
        lastError = nil

        let task = Task<User, Error> { [supabaseRepository] in
            try await supabaseRepository.getCurrentUserData(policy: policy)
        }
        inFlightRefreshTask = task

        defer {
            inFlightRefreshTask = nil
            isLoading = false
        }

        do {
            let user = try await task.value
            if userRevision == startRevision {
                updateLocalUser(user)
                return user
            }
            return self.currentUser ?? user
        } catch {
            lastError = error
            throw error
        }
    }

    /// Actualiza los datos del usuario actual en Supabase, los persiste localmente
    /// y sincroniza `currentUser` y `session` en toda la aplicación.
    @discardableResult
    public func updateCurrentUser(_ updatedUser: User) async throws -> User {
        isLoading = true
        lastError = nil
        defer { isLoading = false }

        var payloadUser = updatedUser
        if payloadUser.id == nil || payloadUser.id?.isEmpty == true {
            payloadUser.id = userId
        }

        do {
            let savedUser = try await supabaseRepository.updateUserData(payloadUser, saveLocally: true)
            updateLocalUser(savedUser)
            return savedUser
        } catch {
            lastError = error
            throw error
        }
    }

    /// Modifica uno o varios campos del usuario actual desde cualquier punto de la app,
    /// guarda los cambios en base de datos y actualiza el estado global de sesión.
    @discardableResult
    public func updateCurrentUser(_ transform: (inout User) -> Void) async throws -> User {
        var baseUser = try await getCurrentUser()
        transform(&baseUser)
        return try await updateCurrentUser(baseUser)
    }

    /// Sincroniza en memoria una actualización local del usuario (por ejemplo, tras editar su perfil).
    public func updateLocalUser(_ user: User) {
        self.currentUser = user
        self.userRevision += 1
        if case .authenticated(let userId, let email, _) = self.session {
            self.session = .authenticated(
                userId: userId,
                email: email ?? (user.email.isEmpty ? nil : user.email),
                userData: user
            )
        } else if let id = user.id, !id.isEmpty {
            self.session = .authenticated(
                userId: id,
                email: user.email.isEmpty ? nil : user.email,
                userData: user
            )
        }
    }
}
