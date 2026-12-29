//
//  NotificationTarget.swift
//  TrustedRoomie
//

import Foundation

/// Lugares de la app que un aviso puede abrir. Es una lista cerrada: el servidor no envía rutas.
nonisolated public enum NotificationTarget: Hashable, Sendable {
    case inbox
    case payments
    case incidents
    case planner
    case roomies
    case profile
    /// Abre la conversación; sin `chatId`, la lista de chats.
    case chat(chatId: String?)
    case listing(listingId: String)
    case invitation(id: String)

    /// Nil si no se indicó pantalla; `.inbox` si no se reconoce o le falta un parámetro.
    public init?(screen: String?, params: [String: String]) {
        guard let screen, !screen.isEmpty else { return nil }

        func id(_ key: String) -> String? {
            guard let value = params[key], !value.isEmpty else { return nil }
            return value.lowercased()
        }

        // Los avisos de invitación llegan como "chat" o "inbox", que es donde los abre Android.
        if screen == "chat" || screen == "inbox", let invitationId = id("invitation_id") {
            self = .invitation(id: invitationId)
            return
        }

        switch screen {
        case "payments": self = .payments
        case "incidents": self = .incidents
        case "planner": self = .planner
        case "roomies": self = .roomies
        case "profile": self = .profile
        case "chat": self = .chat(chatId: id("chat_id"))
        case "listing": self = id("listing_id").map { .listing(listingId: $0) } ?? .inbox
        default: self = .inbox
        }
    }
}

public enum NotificationDestination: Hashable {
    /// Pestaña de la barra inferior. La sección solo cuenta en Pagos.
    case tab(Int, section: PaymentsDestination = .services)
    /// Pantalla sobre la raíz.
    case screen(HomeRoute)
}

@MainActor
extension NotificationTarget {
    /// Dónde vive este destino según el rol. Si el rol no tiene esa pestaña, abre la bandeja.
    public func destination(for role: UserRole) -> NotificationDestination {
        switch self {
        case .chat(let chatId?):
            .screen(.Messages(chatId: chatId))
        case .chat(nil):
            .screen(.Chats)
        case .listing(let listingId):
            .screen(.ListingById(id: listingId))
        case .invitation(let id):
            .screen(.InvitationDetail(id: id))
        case .inbox, .payments, .incidents, .planner, .roomies, .profile:
            tab(for: role).map { .tab($0, section: self == .incidents ? .incidents : .services) } ?? .screen(.NotificationRoute)
        }
    }

    private func tab(for role: UserRole) -> Int? {
        switch role {
        case .tenant, .leaseholder:
            switch self {
            case .payments, .incidents: HomeTabsTenantLeaseholder.payments.id
            case .planner: HomeTabsTenantLeaseholder.planner.id
            case .roomies: HomeTabsTenantLeaseholder.roomies.id
            case .profile: HomeTabsTenantLeaseholder.profile.id
            case .inbox, .chat, .listing, .invitation: nil
            }
        case .registered:
            self == .profile ? HomeTabsRegistered.profile.id : HomeTabsRegistered.notifications.id
        case .new:
            nil
        }
    }
}
