//
//  PaymentRoomieItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Parte de un roomie en un gasto: avatar, nombre, monto y su estado, o el botón si el usuario puede hacer algo.
/// Equivalente en SwiftUI al composable `PaymentRoomieItem` de Jetpack Compose (`ui.components.payments.items`).
public struct PaymentRoomieItem: View {
    public var name: String
    public var amount: String
    public var status: PaymentShareStatusEnum
    public var action: ShareAction?
    public var isLast: Bool
    public var onAction: (() -> Void)?

    public init(
        name: String,
        amount: String,
        status: PaymentShareStatusEnum,
        action: ShareAction? = nil,
        isLast: Bool = false,
        onAction: (() -> Void)? = nil
    ) {
        self.name = name
        self.amount = amount
        self.status = status
        self.action = action
        self.isLast = isLast
        self.onAction = onAction
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                // Avatar circular con inicial
                ZStack {
                    Circle()
                        .fill(Color.roomie.warn)
                        .frame(width: 30, height: 30)

                    Text(name.initials())
                        .font(.dmSans(.semiBold, size: 11.4))
                        .lineSpacing(17.1 - 11.4)
                        .foregroundStyle(Color.roomie.messageText)
                }
                .frame(width: 30, height: 30)

                // Nombre y monto
                VStack(alignment: .leading, spacing: 0) {
                    Text(name)
                        .font(.dmSans(.semiBold, size: 14))
                        .lineSpacing(20 - 14)
                        .foregroundStyle(Color.roomie.ink)

                    Text(amount)
                        .font(.dmSans(.regular, size: 12))
                        .lineSpacing(16 - 12)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let action {
                    Button {
                        onAction?()
                    } label: {
                        Chip(
                            text: action == .notify ? "payments.notify_payment" : "payments.review",
                            color: Color.roomie.pine,
                            textColor: Color.roomie.line
                        )
                        // Área táctil de 44 puntos sin agrandar la fila.
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -10)
                } else {
                    statusChip
                }
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)

            if !isLast {
                Rectangle()
                    .fill(Color.roomie.line)
                    .frame(maxWidth: .infinity)
                    .frame(height: 1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var statusChip: some View {
        switch status {
        case .validado: GreenChip(text: "payments.status.validated")
        case .faltaTitular: YellowChip(text: "payments.status.to_validate")
        case .pendiente, .faltaInquilino: Chip(text: "common.pending")
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 0) {
            PaymentRoomieItem(name: "Mariana", amount: "$4,125", status: .pendiente, action: .notify)
            PaymentRoomieItem(name: "Juan", amount: "$4,125", status: .validado, isLast: true)
        }
        .padding()
    }
}
