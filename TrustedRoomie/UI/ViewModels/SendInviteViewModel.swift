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

    public var moveInDate: Date?
    public var welcomeMessage = ""
    public var monthlyPrice: String
    public var deposit = ""
    public var minimumStayMonths = "6"
    public var paymentDueDay = "5"
    public private(set) var isSending = false
    public var errorMessage: String?

    /// La renta de la casa, si el titular ya la configuró: fija el día de pago.
    public private(set) var houseRent: HouseRent?
    /// Hasta saberlo no se envía: con el precio del anuncio quedaría un monto propio sin que el titular lo note.
    public private(set) var needsHouseRent: Bool
    public private(set) var loadFailed = false

    private let chatId: String
    private let propertyId: String?
    private let repository: any SupabaseRepositoryProtocol

    public init(
        chatId: String,
        listingPrice: Double?,
        propertyId: String? = nil,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared
    ) {
        self.chatId = chatId
        self.propertyId = propertyId
        self.needsHouseRent = propertyId != nil
        self.monthlyPrice = listingPrice.orZero.inputText
        self.repository = supabaseRepository
    }

    public var canSend: Bool { !isSending && !needsHouseRent && invitation != nil }

    /// Con renta de la casa, propone la parte igual y usa su día de pago.
    public func loadHouseRent() async {
        guard needsHouseRent, let propertyId else { return }
        loadFailed = false
        do {
            if let rent = try await repository.getHouseRent(propertyId: propertyId) {
                let share = try await repository.getRentEqualShare(propertyId: propertyId)
                houseRent = rent
                paymentDueDay = String(rent.dueDay)
                monthlyPrice = share.orZero.inputText
            }
            needsHouseRent = false
        } catch {
            e("SendInviteViewModel -> loadHouseRent", error: error)
            loadFailed = true
        }
    }

    /// Nil mientras falte un dato o no sea válido. Los límites son los mismos que comprueba el servidor.
    private var invitation: NewInvitation? {
        let message = welcomeMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let moveInDate, moveInDate.isTodayOrLater,
              let price = Double(monthlyPrice), price > 0, Self.amountRange.contains(price),
              let deposit = Double(deposit), Self.amountRange.contains(deposit),
              let months = Int(minimumStayMonths), (1...60).contains(months),
              let day = Int(paymentDueDay), (1...28).contains(day),
              message.unicodeScalars.count <= 1000 else { return nil }
        return NewInvitation(
            chatId: chatId,
            moveInDate: moveInDate.sqlDay,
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
