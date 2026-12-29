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
                InitialsAvatar(initials: name.initials())

                // Nombre y monto
                VStack(alignment: .leading, spacing: 0) {
                    Text(name)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    Text(amount)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                PaymentShareStatus(status: status, action: action) { onAction?() }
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
}

/// Botón con lo que el usuario puede hacer con una parte, o su estado si no puede hacer nada.
struct PaymentShareStatus: View {
    let status: PaymentShareStatusEnum
    let action: ShareAction?
    let onAction: () -> Void

    var body: some View {
        if let action {
            Button(action: onAction) {
                Chip(
                    text: action == .notify ? "payments.notify_payment" : "payments.review",
                    color: Color.roomie.pineFill,
                    textColor: .white
                )
                // Área táctil de 44 puntos sin agrandar la fila.
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.vertical, -10)
        } else {
            switch status {
            case .validado: GreenChip(text: "payments.status.validated")
            case .faltaTitular: YellowChip(text: "payments.status.to_validate")
            case .pendiente, .faltaInquilino: Chip(text: "common.pending")
            }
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
