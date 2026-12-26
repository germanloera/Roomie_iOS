//
//  NewInvitation.swift
//  TrustedRoomie
//

import Foundation

/// Parámetros de la función `send_invitation`. El anuncio, el titular y el destinatario salen del chat.
nonisolated public struct NewInvitation: Encodable, Hashable, Sendable {
    public var chatId: String
    /// `yyyy-MM-dd`
    public var moveInDate: String
    public var welcomeMessage: String
    public var monthlyPrice: Double
    public var deposit: Double
    public var minimumStayMonths: Int
    public var paymentDueDay: Int

    enum CodingKeys: String, CodingKey {
        case chatId = "p_chat_id"
        case moveInDate = "p_move_in_date"
        case welcomeMessage = "p_message"
        case monthlyPrice = "p_monthly_price"
        case deposit = "p_deposit"
        case minimumStayMonths = "p_minimum_stay_months"
        case paymentDueDay = "p_payment_due_day"
    }
}
