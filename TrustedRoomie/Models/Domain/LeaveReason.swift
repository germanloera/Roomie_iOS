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

    public var label: String {
        switch self {
        case .cambioDeCiudad: return L10n.string("roomies.leave_reason.city")
        case .trabajo: return L10n.string("roomies.leave_reason.job")
        case .finDeContrato: return L10n.string("roomies.leave_reason.contract")
        case .convivencia: return L10n.string("roomies.leave_reason.coliving")
        case .otro: return L10n.string("roomies.leave_reason.other")
        }
    }

    /// "razón — comentario", o solo la razón si no hay comentario.
    public func text(comment: String) -> String {
        let trimmed = comment.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? rawValue : "\(rawValue) — \(trimmed)"
    }
}
