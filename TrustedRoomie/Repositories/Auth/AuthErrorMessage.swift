//
//  AuthErrorMessage.swift
//  TrustedRoomie
//

import Foundation
import Supabase

nonisolated extension Error {
    /// Texto para el usuario. Supabase solo da mensajes técnicos en inglés.
    func authMessage(invalidCredentials: String = "auth.error.invalid_credentials") -> String {
        let key = switch (self as? AuthError)?.errorCode {
        case .invalidCredentials: invalidCredentials
        case .emailExists, .userAlreadyExists: "auth.error.email_exists"
        case .weakPassword: "auth.error.weak_password"
        case .samePassword: "auth.error.same_password"
        case .otpExpired: "auth.error.invalid_code"
        case .validationFailed, ErrorCode("email_address_invalid"): "auth.error.invalid_email"
        case .overRequestRateLimit, .overEmailSendRateLimit: "auth.error.too_many_attempts"
        default: "auth.error.generic"
        }
        return L10n.string(key)
    }
}
