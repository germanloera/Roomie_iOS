//
//  SendInviteViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Formulario con el que el titular invita a la persona con la que tiene un chat.
@Observable
@MainActor
public final class SendInviteViewModel {
    /// Tope de las columnas `numeric(12,2)`.
    private static let amountRange = 0.0..<10_000_000_000

    public var moveInDate = Date()
    public var welcomeMessage = ""
    public var monthlyPrice: String
    public var deposit = ""
    public var minimumStayMonths = "6"
    public var paymentDueDay = "5"
    public private(set) var isSending = false
    public var errorMessage: String?

    private let chatId: String
    private let repository: any SupabaseRepositoryProtocol

    public init(
        chatId: String,
        listingPrice: Double?,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared
    ) {
        self.chatId = chatId
        self.monthlyPrice = listingPrice.orZero.inputText
        self.repository = supabaseRepository
    }

    public var canSend: Bool { !isSending && invitation != nil }

    /// Nil mientras falte un dato o no sea válido. Los límites son los mismos que comprueba el servidor.
    private var invitation: NewInvitation? {
        let message = welcomeMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let price = Double(monthlyPrice), price > 0, Self.amountRange.contains(price),
              let deposit = Double(deposit), Self.amountRange.contains(deposit),
              let months = Int(minimumStayMonths), (1...60).contains(months),
              let day = Int(paymentDueDay), (1...28).contains(day),
              message.unicodeScalars.count <= 1000 else { return nil }
        return NewInvitation(
            chatId: chatId,
            // El día que eligió el usuario en su zona horaria, no en GMT.
            moveInDate: moveInDate.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day()),
            welcomeMessage: message,
            monthlyPrice: price,
            deposit: deposit,
            minimumStayMonths: months,
            paymentDueDay: day
        )
    }

    /// Devuelve `true` solo si la invitación quedó guardada.
    public func send() async -> Bool {
        guard !isSending, let invitation else { return false }
        isSending = true
        defer { isSending = false }
        do {
            try await repository.sendInvitation(invitation)
            return true
        } catch {
            e("SendInviteViewModel -> send", error: error)
            errorMessage = (error as? InvitationError)?.errorDescription ?? L10n.string("invitation.error.send")
            return false
        }
    }
}
