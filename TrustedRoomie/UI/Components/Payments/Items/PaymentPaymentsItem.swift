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
    /// Parte del usuario, si es inquilino: se muestra su importe y su acción sin abrir el reparto.
    public var ownEntry: RoomiePaymentEntry?
    /// Vacío muestra solo la cabecera, como en Inicio.
    public var roomies: [RoomiePaymentEntry]
    public var onRoomieAction: ((RoomiePaymentEntry) -> Void)?
    @State private var isExpanded = false

    public init(
        title: String,
        dueDate: String,
        totalAmount: String,
        ownEntry: RoomiePaymentEntry? = nil,
        roomies: [RoomiePaymentEntry] = [],
        onRoomieAction: ((RoomiePaymentEntry) -> Void)? = nil
    ) {
        self.title = title
        self.dueDate = dueDate
        self.totalAmount = totalAmount
        self.ownEntry = ownEntry
        self.roomies = roomies
        self.onRoomieAction = onRoomieAction
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .roomieFont(roomies.isEmpty ? .bodyStrong : .heading)
                        .foregroundStyle(Color.roomie.ink)

                    Text(dueDate)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: 0) {
                    Text(ownEntry?.amount ?? totalAmount)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    if ownEntry != nil {
                        Text(L10n.Payments.ofTotal(totalAmount))
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                    }
                }
                .multilineTextAlignment(.trailing)
            }

            if !roomies.isEmpty {
                HStack(spacing: 12) {
                    splitToggle
                    if !isExpanded, let ownEntry {
                        PaymentShareStatus(status: ownEntry.status, action: ownEntry.action) {
                            onRoomieAction?(ownEntry)
                        }
                    }
                }
            }

            if isExpanded {
                ForEach(roomies) { roomie in
                    PaymentRoomieItem(
                        name: roomie.name,
                        amount: roomie.amount,
                        status: roomie.status,
                        action: roomie.action,
                        isLast: roomie.id == roomies.last?.id
                    ) {
                        onRoomieAction?(roomie)
                    }
                }
            }
        }
        .flatRow()
    }

    private var splitToggle: some View {
        let settled = roomies.count { $0.status == .validado }
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
        } label: {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(roomies) { roomie in
                        Circle().fill(dotColor(roomie.status)).frame(width: 8, height: 8)
                    }
                }
                .accessibilityHidden(true)

                Text(isExpanded ? L10n.string("payments.split.hide") : L10n.Payments.showSplit(settled, of: roomies.count))
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func dotColor(_ status: PaymentShareStatusEnum) -> Color {
        switch status {
        case .validado: Color.roomie.ok
        case .faltaTitular: Color.roomie.warn
        case .pendiente, .faltaInquilino: Color.roomie.line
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
            PaymentPaymentsItem(title: "Internet", dueDate: "Vence 8 jul", totalAmount: "$599")
        }
        .padding()
    }
}
