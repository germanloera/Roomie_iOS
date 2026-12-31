//
//  PaymentIncidentItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Un incidente de la casa, con su estado y el pago vinculado si lo tiene.
/// Equivalente en SwiftUI al composable `PaymentIncidentItem` de Jetpack Compose (`ui.components.payments.items`).
struct PaymentIncidentItem: View {
    let title: String
    let categoryAndDate: String
    let descriptionText: String
    let isOpen: Bool
    var linkedPayment: String?
    /// Nil si el usuario no puede resolverlo.
    var onResolve: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Con letra de accesibilidad el chip no cabe al lado del título.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                IconCircle(
                    systemName: isOpen ? "checkmark.shield" : "checkmark",
                    tint: isOpen ? Color.roomie.onClayContainer : Color.roomie.onPineContainer,
                    background: isOpen ? Color.roomie.clayContainer : Color.roomie.pineContainer
                )

                layout {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(title)
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(Color.roomie.ink)

                        Text(categoryAndDate)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if isOpen {
                        YellowChip(text: "common.pending")
                    } else {
                        GreenChip(text: "home.incident.resolved")
                    }
                }
            }
            .accessibilityElement(children: .combine)

            Text(descriptionText)
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.ink.opacity(0.8))

            if let linkedPayment {
                HStack(spacing: 8) {
                    Image(systemName: "creditcard")
                        .accessibilityLabel("payments.incident.linked_payment")
                    Text(linkedPayment)
                }
                .roomieFont(.captionStrong)
                .foregroundStyle(Color.roomie.pine)
                .accessibilityElement(children: .combine)
            }

            if let onResolve {
                BaseSimpleButton(text: "incidents.resolve", systemIcon: "checkmark", onTap: onResolve)
                    // Del ancho de su texto, salvo que la letra sea muy grande y no quepa.
                    .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: false)
                    .accessibilityLabel(Text(verbatim: "\(L10n.string("incidents.resolve")), \(title)"))
                    // El símbolo "checkmark" hace que VoiceOver lo anuncie como seleccionado.
                    .accessibilityRemoveTraits(.isSelected)
            }
        }
        .flatRow()
    }
}

#Preview {
    VStack(spacing: 12) {
        PaymentIncidentItem(
            title: "Cristal roto", categoryAndDate: "Accidente · 8 jul", descriptionText: "Se rompió la ventana.",
            isOpen: true, linkedPayment: "$1,200 · vence 12 jul"
        ) {}
        PaymentIncidentItem(
            title: "Fuga", categoryAndDate: "Mantenimiento · 8 jul", descriptionText: "Gotea la llave.", isOpen: false
        )
    }
    .padding()
    .bg()
}
