//
//  LeaveReason.swift
//  TrustedRoomie
//

import Foundation

/// Razones para solicitar una salida. `rawValue` es el texto que se guarda en `exit_requests.reason`,
/// siempre en español sin importar el idioma de la app.
nonisolated public enum LeaveReason: String, CaseIterable, Identifiable, Sendable {
    case cambioDeCiudad = "Cambio de ciudad"
    case trabajo = "Trabajo"
    case finDeContrato = "Fin de contrato"
    case convivencia = "Convivencia"
    case otro = "Otro"

    public var id: String { rawValue }

    @MainActor
    public var label: String {
        switch self {
        case .cambioDeCiudad: return L10n.string("roomies.leave_reason.city", defaultValue: rawValue)
        case .trabajo: return L10n.string("roomies.leave_reason.job", defaultValue: rawValue)
        case .finDeContrato: return L10n.string("roomies.leave_reason.contract", defaultValue: rawValue)
        case .convivencia: return L10n.string("roomies.leave_reason.coliving", defaultValue: rawValue)
        case .otro: return L10n.string("roomies.leave_reason.other", defaultValue: rawValue)
        }
    }

    /// "razón — comentario", o solo la razón si no hay comentario.
    public func text(comment: String) -> String {
        let trimmed = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? rawValue : "\(rawValue) — \(trimmed)"
    }
}
