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

                if let errorMessage {
                    Text(errorMessage)
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.destructive)
                }

                GreenCTAButton(text: isSubmitting ? "payments.sending" : action, onTap: onAction)
                    .formSubmitState(isEnabled: isEnabled && !isSubmitting, isSubmitting: false)
            }
            .padding(24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }
}

/// Texto secundario de las hojas de pagos.
struct PaymentSheetNote: View {
    let text: String

    var body: some View {
        Text(text)
            .roomieFont(.caption)
            .foregroundStyle(Color.roomie.mute)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
