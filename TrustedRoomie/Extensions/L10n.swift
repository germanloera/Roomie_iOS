//
//  L10n.swift
//  TrustedRoomie
//
//  Created by Senior iOS Developer on 11/27/26.
//

import Foundation
import SwiftUI

/// Representación unificada de texto para componentes UI que soporta claves localizadas literales y strings directos sin boilerplate.
public struct LocalizedText: ExpressibleByStringLiteral, Sendable {
    public let key: LocalizedStringKey?
    public let raw: String?
    public let isEmpty: Bool

    public init(stringLiteral value: String) {
        if value.isEmpty {
            self.key = nil
            self.raw = ""
            self.isEmpty = true
        } else {
            self.key = LocalizedStringKey(value)
            self.raw = value
            self.isEmpty = false
        }
    }

    public init(_ key: LocalizedStringKey) {
        self.key = key
        self.raw = nil
        self.isEmpty = false
    }

    public init(_ raw: String) {
        if raw.isEmpty {
            self.key = nil
            self.raw = ""
            self.isEmpty = true
        } else {
            self.key = LocalizedStringKey(raw)
            self.raw = raw
            self.isEmpty = false
        }
    }

    public init(verbatim: String) {
        self.key = nil
        self.raw = verbatim
        self.isEmpty = verbatim.isEmpty
    }

    public var text: Text {
        if let key {
            return Text(key)
        } else if let raw {
            return Text(verbatim: raw)
        } else {
            return Text(verbatim: "")
        }
    }
}

/// Utilidad y espacio de nombres tipado para la localización en la aplicación.
public enum L10n {
    /// Resuelve una clave localizada en un `String` estándar para su uso en APIs que requieren texto dinámico o alerts.
    public nonisolated static func string(_ key: String, defaultValue: String? = nil) -> String {
        Bundle.main.localizedString(forKey: key, value: defaultValue, table: nil)
    }

    // MARK: - Validaciones Dinámicas
    public enum Validation {
        public static func notEmpty() -> String {
            string("validation.not_empty")
        }

        public static func minLength(_ min: Int) -> String {
            String(localized: "validation.min_length \(min)")
        }

        public static func maxLength(_ max: Int) -> String {
            String(localized: "validation.max_length \(max)")
        }

        public static func emailInvalid() -> String {
            string("validation.email_invalid")
        }

        public static func passwordsDoNotMatch() -> String {
            string("validation.passwords_do_not_match")
        }
    }

    // MARK: - Permisos Dinámicos
    public enum Permissions {
        public static func alertTitle(_ permission: String) -> String {
            String(localized: "permissions.alert_title \(permission)")
        }
    }

    // MARK: - Autenticación
    public enum Auth {
        public static func recoveryConfirmation(_ email: String) -> String {
            String(localized: "auth.recovery_confirm.message \(email)")
        }
    }

    // MARK: - Home
    public enum Home {
        public static func greeting(_ name: String) -> String {
            String(localized: "home.header.greeting \(name)")
        }

        public static func moveIn(_ date: String) -> String {
            String(localized: "home.invitation.move_in \(date)")
        }

        public static func paymentDue(_ date: String) -> String {
            String(localized: "home.payment.due \(date)")
        }

        public static func pendingConfirmations(_ count: Int) -> String {
            String(localized: "home.overview.pending_confirmation \(count)")
        }

        public static func nextPayment(_ name: String, _ date: String) -> String {
            String(localized: "home.hero.next_payment \(name) \(date)")
        }

        public static func paymentWasDue(_ name: String, _ date: String) -> String {
            String(localized: "home.hero.payment_was_due \(name) \(date)")
        }

        public static func overduePayments(_ count: Int) -> String {
            String(localized: "home.alert.overdue_payments \(count)")
        }

        public static func lateRent(_ count: Int) -> String {
            String(localized: "home.alert.late_rent \(count)")
        }

        public static func openIncidents(_ count: Int) -> String {
            String(localized: "home.alert.open_incidents \(count)")
        }

        public static func owes(_ amount: String) -> String {
            String(localized: "home.balances.owes \(amount)")
        }
    }

    // MARK: - Pagos
    public enum Payments {
        public static func ofTotal(_ total: String) -> String {
            String(localized: "payments.of_total \(total)")
        }

        public static func percentComplete(_ percent: Int) -> String {
            String(localized: "payments.percent_complete \(percent)")
        }

        public static func overdueSince(_ date: String) -> String {
            String(localized: "payments.overdue_since \(date)")
        }

        public static func amountDue(_ amount: String, _ date: String) -> String {
            String(localized: "payments.amount_due \(amount) \(date)")
        }

        public static func reviewTitle(_ name: String) -> String {
            String(localized: "payments.review_title \(name)")
        }

        public static func split(people: Int, each: String) -> String {
            String(localized: "bottomsheet.shared_payment.split_info \(people) \(each)")
        }

        public static func rent(_ month: String) -> String {
            String(localized: "rent.month \(month)")
        }

        public static func rentAdjustment(_ month: String) -> String {
            String(localized: "rent.adjustment \(month)")
        }

        public static func rentDueDay(_ day: Int) -> String {
            String(localized: "rent.due_day \(day)")
        }

        public static func advance(_ month: String) -> String {
            String(localized: "rent.advance \(month)")
        }

        public static func rentStarts(_ month: String) -> String {
            String(localized: "rent.starts \(month)")
        }

        public static func rentEach(_ amount: String) -> String {
            String(localized: "rent.each \(amount)")
        }

        public static func rentUnassigned(_ amount: String) -> String {
            String(localized: "rent.unassigned \(amount)")
        }

        public static func settleMessage(_ name: String, _ amount: String) -> String {
            String(localized: "payments.settle_message \(name) \(amount)")
        }

        public static func titularPart(_ amount: String) -> String {
            String(localized: "bottomsheet.shared_payment.titular_part \(amount)")
        }
    }

    // MARK: - Notificaciones
    public enum Notifications {
        public static func openInbox(unread: Int) -> String {
            String(localized: "notifications.open_inbox \(unread)")
        }
    }

    // MARK: - Perfil
    public enum Profile {
        public static func reviewsTitle(_ count: Int) -> String {
            String(localized: "profile.reviews.title_count \(count)")
        }

        public static func tenantIn(_ zone: String) -> String {
            String(localized: "profile.role.tenant_in \(zone)")
        }

        public static func stars(_ count: Int) -> String {
            String(localized: "profile.stats.stars \(count)")
        }
    }

    // MARK: - Roomies
    public enum Roomies {
        public static func membersCount(_ count: Int) -> String {
            String(localized: "roomies.header.members_count \(count)")
        }

        public static func exitDebt(_ amount: String) -> String {
            String(localized: "roomies.exit.debt \(amount)")
        }

        public static func exitDebtTitular(_ amount: String) -> String {
            String(localized: "roomies.exit.debt_titular \(amount)")
        }

        public static func invitedBy(_ name: String) -> String {
            String(localized: "invitation.hero \(name)")
        }

        public static func pendingInvitations(_ count: Int) -> String {
            String(localized: "roomies.hero.pending_invitations \(count)")
        }

        public static func since(_ date: String) -> String {
            String(localized: "roomies.member.since \(date)")
        }

        public static func average(_ stars: Double) -> String {
            String(localized: "roomies.leaving_request.average \(String(format: "%.1f", stars))")
        }
    }

    // MARK: - Agenda
    public enum Planner {
        public static func ofHouse(_ total: Int) -> String {
            String(localized: "planner.hero.of_house \(total)")
        }

        public static func deleteMessage(_ title: String) -> String {
            String(localized: "planner.delete_message \(title)")
        }
    }

    // MARK: - Listados y Propiedades
    public enum Listing {
        public static func pricePerMonth(_ price: String) -> String {
            String(localized: "listing.price_per_month \(price)")
        }

        public static func availableSpots(_ count: Int) -> String {
            String(localized: "listing.available_spots \(count)")
        }

        public static func bathroomsCount(_ count: Int) -> String {
            String(localized: "listing.bathrooms_count \(count)")
        }

        public static func makeCover(_ number: Int) -> String {
            String(localized: "listing.photos.make_cover \(number)")
        }

        public static func removePhoto(_ number: Int) -> String {
            String(localized: "listing.photos.remove \(number)")
        }

        public static func publishedCount(_ count: Int) -> String {
            String(localized: "listing.manage.published_count \(count)")
        }

        public static func deleteMessage(_ title: String) -> String {
            String(localized: "bottomsheet.delete_listing.message \(title)")
        }

        public static func visibleZone(_ zone: String) -> String {
            String(localized: "listing.detail.visible_zone \(zone)")
        }

        /// `visibleZone` es el resultado de `visibleZone(_:)`, para poder resaltarlo dentro del aviso.
        public static func visibleZoneNotice(_ visibleZone: String) -> String {
            String(localized: "listing.detail.visible_zone_notice \(visibleZone)")
        }

        public static func reviewAuthor(_ author: String, about target: String) -> String {
            String(localized: "listing.review.author_about \(author) \(target)")
        }

        public static func exactAddress(_ address: String) -> String {
            String(localized: "listing.detail.exact_address \(address)")
        }

        public static func ownerAndReviews(_ count: Int) -> String {
            String(localized: "listing.detail.owner_reviews \(count)")
        }
    }
}
