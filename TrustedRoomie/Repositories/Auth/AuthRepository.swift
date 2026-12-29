//
//  AuthRepository.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation
import Combine

/// Contrato para el repositorio de autenticación y sesión de usuario.
public protocol AuthRepository: Sendable {
    /// Flujo reactivo con el estado actual de la sesión del usuario.
    var session: AsyncStream<UserSession> { get }

    /// Publisher Combine para suscripciones reactivas en SwiftUI o ViewModel.
    var sessionPublisher: AnyPublisher<UserSession, Never> { get }

    /// Registra un nuevo usuario con email, contraseña y nombre en los metadatos.
    func signUp(email: String, password: String, name: String) async -> AuthResult

    /// Inicia sesión con correo y contraseña.
    func signIn(email: String, password: String) async -> AuthResult

    /// Vuelve a leer el usuario de la base de datos y lo publica en `session`.
    /// No publica nada si la sesión se cerró o cambió de usuario durante la lectura.
    func refreshSessionUser() async throws -> User

    /// Cierra la sesión activa en Supabase.
    func signOut() async throws

    /// Cambia la contraseña de la sesión actual, después de comprobar la anterior.
    func changePassword(current: String, new: String) async -> AuthResult

    /// Envía un código de recuperación. No indica si el correo tiene cuenta.
    func sendRecoveryCode(email: String) async -> AuthResult

    /// Comprueba el código del correo, inicia sesión y guarda la contraseña nueva.
    func resetPassword(email: String, code: String, newPassword: String) async -> AuthResult
}
