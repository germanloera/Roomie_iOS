//
//  PaymentPaymentsItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Un gasto. Se despliega para ver la parte de cada persona.
/// Equivalente en SwiftUI al composable `PaymentPaymentsItem` de Jetpack Compose (`ui.components.payments.items`).
struct PaymentPaymentsItem<Details: View>: View {
    let title: String
    let dueText: String
    let amount: String
    var isSettled = false
    /// Nil si ninguna parte le toca al usuario.
    var status: BalanceStatus?
    /// Un `PaymentRoomieItem` por persona.
    @ViewBuilder let details: Details

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                header
            }
            .buttonStyle(.plain)
            .accessibilityValue(Text(isExpanded ? "common.expanded" : "common.collapsed"))
            // El símbolo "checkmark" del chip hace que VoiceOver lo anuncie como seleccionado.
            .accessibilityRemoveTraits(.isSelected)

            if isExpanded {
                VStack(spacing: 0) { details }
                    .padding(.leading, 12)
                    .padding(.bottom, 12)
            }
        }
        .flatRow(verticalPadding: 0)
    }

    private var header: some View {
        // Con letra de accesibilidad el importe y el chip no caben al lado del nombre.
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))

        return HStack(spacing: 12) {
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .roomieFont(.heading)
                        .foregroundStyle(Color.roomie.ink)

                    Text(dueText)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: isLarge ? .leading : .trailing, spacing: 4) {
                    Text(amount)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    if isSettled {
                        GreenChip(text: "payments.filter.settled", systemIcon: "checkmark")
                    } else if let status {
                        BalanceChip(status: status)
                    }
                }
            }

            Image(systemName: "chevron.down")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.roomie.mute)
                .rotationEffect(.degrees(isExpanded ? 180 : 0))
                .accessibilityHidden(true)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

#Preview {
    VStack(spacing: 12) {
        PaymentPaymentsItem(title: "Renta julio", dueText: "Vence 5 jul · de $8,250", amount: "$4,125", status: .overdue) {
            PaymentRoomieItem(name: "Mariana", amount: "$4,125", status: .faltaTitular, action: .review, about: "Mariana, Renta julio")
            PaymentRoomieItem(name: "Alejandro", amount: "$4,125", status: .validado, isLast: true)
        }
        PaymentPaymentsItem(title: "Internet", dueText: "Vence 8 jul", amount: "$599", isSettled: true) {}
    }
    .padding()
    .bg()
}
