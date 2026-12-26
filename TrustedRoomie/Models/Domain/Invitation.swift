//
//  Invitation.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de invitación correspondiente a la tabla `invitations` en Supabase.
nonisolated public struct Invitation: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var listingId: String
    public var titularUserId: String
    public var recipientUserId: String
    public var proposedMoveInDate: String
    public var welcomeMessage: String
    public var agreedMonthlyPrice: Double
    public var agreedDeposit: Double
    public var agreedMinimumStayMonths: Int
    public var agreedPaymentDueDay: Int
    public var status: InvitationStatusEnum
    public var respondedAt: String?
    public var createdAt: String
    public var updatedAt: String
    /// Usuario invitado, embebido con `users:user_profiles!recipient_user_id(name, nickname)`. Solo trae los campos solicitados.
    public var users: User?
    /// Titular que invita. Solo presente cuando la consulta lo embebe.
    public var titular: User?

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case titularUserId = "titular_user_id"
        case recipientUserId = "recipient_user_id"
        case proposedMoveInDate = "proposed_move_in_date"
        case welcomeMessage = "welcome_message"
        case agreedMonthlyPrice = "agreed_monthly_price"
        case agreedDeposit = "agreed_deposit"
        case agreedMinimumStayMonths = "agreed_minimum_stay_months"
        case agreedPaymentDueDay = "agreed_payment_due_day"
        case status
        case respondedAt = "responded_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case users
        case titular
    }

    public init(
        id: String = "",
        listingId: String = "",
        titularUserId: String = "",
        recipientUserId: String = "",
        proposedMoveInDate: String = "",
        welcomeMessage: String = "",
        agreedMonthlyPrice: Double = 0,
        agreedDeposit: Double = 0,
        agreedMinimumStayMonths: Int = 6,
        agreedPaymentDueDay: Int = 5,
        status: InvitationStatusEnum = .pendiente,
        respondedAt: String? = nil,
        createdAt: String = "",
        updatedAt: String = "",
        users: User? = nil,
        titular: User? = nil
    ) {
        self.id = id
        self.listingId = listingId
        self.titularUserId = titularUserId
        self.recipientUserId = recipientUserId
        self.proposedMoveInDate = proposedMoveInDate
        self.welcomeMessage = welcomeMessage
        self.agreedMonthlyPrice = agreedMonthlyPrice
        self.agreedDeposit = agreedDeposit
        self.agreedMinimumStayMonths = agreedMinimumStayMonths
        self.agreedPaymentDueDay = agreedPaymentDueDay
        self.status = status
        self.respondedAt = respondedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.users = users
        self.titular = titular
    }
}
