//
//  PaymentPaymentsItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Parte de un roomie dentro de la tarjeta de un gasto.
public struct RoomiePaymentEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var amount: String
    public var status: PaymentShareStatusEnum
    /// Lo que el usuario puede hacer con esta parte. Con nil se muestra el estado.
    public var action: ShareAction?

    public init(id: String, name: String, amount: String, status: PaymentShareStatusEnum, action: ShareAction? = nil) {
        self.id = id
        self.name = name
        self.amount = amount
        self.status = status
        self.action = action
    }
}

/// Tarjeta principal de resumen de pago (ej. renta) con desglose opcional por cada roomie ocupante.
/// Equivalente en SwiftUI al composable `PaymentPaymentsItem` de Jetpack Compose (`ui.components.payments.items`).
public struct PaymentPaymentsItem: View {
    public var title: String
    public var dueDate: String
    public var totalAmount: String
    public var showUserDetail: Bool
    public var roomies: [RoomiePaymentEntry]
    public var onRoomieAction: ((RoomiePaymentEntry) -> Void)?

    public init(
        title: String,
        dueDate: String,
        totalAmount: String,
        showUserDetail: Bool = true,
        roomies: [RoomiePaymentEntry] = [],
        onRoomieAction: ((RoomiePaymentEntry) -> Void)? = nil
    ) {
        self.title = title
        self.dueDate = dueDate
        self.totalAmount = totalAmount
        self.showUserDetail = showUserDetail
        self.roomies = roomies
        self.onRoomieAction = onRoomieAction
    }

    private var titleFont: Font {
        if showUserDetail {
            return .fraunces(.semiBold, size: 20)
        } else {
            return .dmSans(.semiBold, size: 20)
        }
    }

    public var body: some View {
        BaseCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                // Fila de encabezado: concepto + fecha vs monto total
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(title)
                            .font(titleFont)
                            .lineSpacing(28 - 20)
                            .foregroundStyle(Color.roomie.ink)

                        Text(dueDate)
                            .font(.dmSans(.regular, size: 12))
                            .lineSpacing(16 - 12)
                            .foregroundStyle(Color.roomie.mute)
                    }

                    Spacer()

                    Text(totalAmount)
                        .font(.dmSans(.extraBold, size: 16))
                        .lineSpacing(24 - 16)
                        .foregroundStyle(Color.roomie.ink)
                        .multilineTextAlignment(.trailing)
                }
                .frame(maxWidth: .infinity)

                // Desglose opcional por usuario
                if showUserDetail {
                    VStack(spacing: 0) {
                        ForEach(Array(roomies.enumerated()), id: \.element.id) { index, roomie in
                            PaymentRoomieItem(
                                name: roomie.name,
                                amount: roomie.amount,
                                status: roomie.status,
                                action: roomie.action,
                                isLast: index == roomies.count - 1
                            ) {
                                onRoomieAction?(roomie)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            PaymentPaymentsItem(title: "Renta julio", dueDate: "Vence 5 jul", totalAmount: "$8,250", roomies: [
                RoomiePaymentEntry(id: "1", name: "Mariana", amount: "$4,125", status: .faltaTitular, action: .review),
                RoomiePaymentEntry(id: "2", name: "Alejandro", amount: "$4,125", status: .validado)
            ])
            PaymentPaymentsItem(title: "Internet", dueDate: "Vence 8 jul", totalAmount: "$599", showUserDetail: false)
        }
        .padding()
    }
}
