//
//  PaymentSheetContent.swift
//  TrustedRoomie
//

import SwiftUI

/// Estructura común de las hojas de pagos: título, cerrar, contenido, error y botón principal.
struct PaymentSheetContent<Content: View>: View {
    let title: String
    let action: LocalizedText
    let isEnabled: Bool
    let isSubmitting: Bool
    let errorMessage: String?
    let onClose: () -> Void
    let onAction: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center, spacing: 12) {
                    Text(title)
                        .roomieFont(.heading)
                        .foregroundStyle(Color.roomie.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button(action: onClose) {
                        Image("close_icon")
                            .renderingMode(.template)
                            .foregroundStyle(Color.roomie.ink)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("common.close")
                }

                // Lo capturado no cambia mientras se envía.
                Group { content }
                    .disabled(isSubmitting)

                FormErrorText(message: errorMessage)

                GreenCTAButton(text: isSubmitting ? "payments.sending" : action, onTap: onAction)
                    .formSubmitState(isEnabled: isEnabled && !isSubmitting, isSubmitting: false)
            }
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }
}

/// De qué gasto trata la hoja y cuánto es.
struct PaymentSheetSummary<Leading: View>: View {
    let payment: SharedPayment?
    let amount: Double
    @ViewBuilder let leading: Leading

    var body: some View {
        FlatRow(
            title: payment?.displayName ?? "",
            subtitle: payment.map { L10n.Home.paymentDue($0.dueDate.shortSQLDate) } ?? "",
            leading: { leading },
            detail: {
                Text(amount.currencyText(nil))
                    .roomieFont(.title)
                    .foregroundStyle(Color.roomie.ink)
            }
        )
    }
}

/// Texto secundario de las hojas de pagos. Con ícono, va en un recuadro.
struct PaymentSheetNote: View {
    let text: String
    var systemIcon: String?

    var body: some View {
        if let systemIcon {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: systemIcon).accessibilityHidden(true)
                Text(text).frame(maxWidth: .infinity, alignment: .leading)
            }
            .roomieFont(.caption)
            .foregroundStyle(Color.roomie.onPineContainer)
            .padding(16)
            .background(Color.roomie.pineContainer, in: RoomieShapes.medium)
        } else {
            Text(text)
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.mute)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
