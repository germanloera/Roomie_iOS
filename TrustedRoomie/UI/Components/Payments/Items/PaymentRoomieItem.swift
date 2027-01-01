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
    public var isExempt: Bool
    public var action: ShareAction?
    /// De qué es la acción, para VoiceOver.
    public var about: String
    public var isLast: Bool
    public var onAction: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var typeSize

    public init(
        name: String,
        amount: String,
        status: PaymentShareStatusEnum,
        isExempt: Bool = false,
        action: ShareAction? = nil,
        about: String = "",
        isLast: Bool = false,
        onAction: (() -> Void)? = nil
    ) {
        self.name = name
        self.amount = amount
        self.status = status
        self.isExempt = isExempt
        self.action = action
        self.about = about
        self.isLast = isLast
        self.onAction = onAction
    }

    public var body: some View {
        // Con letra de accesibilidad el botón o el estado no caben al lado del nombre.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))

        VStack(spacing: 0) {
            HStack(spacing: 8) {
                // Avatar circular con inicial
                InitialsAvatar(initials: name.initials())

                layout {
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
                    .accessibilityElement(children: .combine)

                    if let action {
                        ShareActionButton(action: action, about: about) { onAction?() }
                    } else {
                        ShareStatusChip(status: status, isExempt: isExempt)
                    }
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
}

/// Estado de una parte.
struct ShareStatusChip: View {
    let status: PaymentShareStatusEnum
    var isExempt = false

    var body: some View {
        switch status {
        case _ where isExempt:
            // VoiceOver leía el icono como "Me gusta".
            GreenChip(text: "payments.status.exempt", systemIcon: "hand.thumbsup")
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("payments.status.exempt")
        case .validado: GreenChip(text: "payments.status.validated")
        case .faltaTitular: YellowChip(text: "payments.status.to_validate")
        case .pendiente, .faltaInquilino: Chip(text: "common.pending")
        }
    }
}

/// Botón para avisar, revisar o saldar una parte. VoiceOver dice de qué es: todos se llaman igual.
struct ShareActionButton: View {
    let action: ShareAction
    let about: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(text)
                .roomieFont(.captionStrong)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .frame(minHeight: 44)
                .background(Color.roomie.pineFill, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(text), \(about)"))
    }

    private var text: String {
        switch action {
        case .notify: L10n.string("payments.notify_payment")
        case .review: L10n.string("payments.review")
        case .settle: L10n.string("payments.settle")
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 0) {
            PaymentRoomieItem(name: "Mariana", amount: "$4,125", status: .pendiente, action: .notify, about: "Internet")
            PaymentRoomieItem(name: "Juan", amount: "$4,125", status: .validado, isLast: true)
        }
        .padding()
    }
}
