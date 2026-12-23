//
//  NotificationSpec.swift
//  TrustedRoomie
//

import Foundation

nonisolated public struct NotificationSpec: Hashable, Sendable {
    /// Imagen de Assets.
    public let icon: String
    /// Destino cuando el aviso no trae `target_screen`.
    public let defaultTarget: NotificationTarget
}

nonisolated extension NotificationKindEnum {
    /// Único lugar donde se define cómo se comporta cada tipo de aviso.
    /// Sin `default`: al agregar un tipo, el compilador obliga a completarlo aquí.
    public var spec: NotificationSpec {
        switch self {
        case .chat:
            NotificationSpec(icon: "message", defaultTarget: .chat(chatId: nil))
        case .invite:
            NotificationSpec(icon: "outline_mail_24", defaultTarget: .inbox)
        case .reject:
            NotificationSpec(icon: "close_icon", defaultTarget: .inbox)
        case .exit:
            NotificationSpec(icon: "exit_icon", defaultTarget: .roomies)
        case .pay, .cost:
            NotificationSpec(icon: "payments_icon", defaultTarget: .payments)
        case .task:
            NotificationSpec(icon: "outline_check_24", defaultTarget: .planner)
        case .event:
            NotificationSpec(icon: "calendar_icon", defaultTarget: .planner)
        case .incident:
            NotificationSpec(icon: "home_icon_svg", defaultTarget: .incidents)
        case .review:
            NotificationSpec(icon: "ic_profile", defaultTarget: .profile)
        case .general:
            NotificationSpec(icon: "outline_notifications_24", defaultTarget: .inbox)
        }
    }
}
