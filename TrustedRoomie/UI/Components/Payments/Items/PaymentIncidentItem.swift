//
//  PaymentIncidentItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Tarjeta que representa una incidencia con detalle opcional y estado de pago vinculado.
/// Equivalente en SwiftUI al composable `PaymentIncidentItem` de Jetpack Compose (`ui.components.payments.items`).
public struct PaymentIncidentItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var title: String
    public var categoryAndDate: String
    public var statusText: String
    /// nil muestra solo la cabecera, como en Inicio.
    public var descriptionText: String?
    public var linkedPaymentDetail: String?
    public var isSubmitting: Bool
    /// nil si el usuario no puede resolverlo.
    public var onResolve: (() -> Void)?

    @State private var isConfirming = false

    public init(
        title: String,
        categoryAndDate: String,
        statusText: String,
        descriptionText: String? = nil,
        linkedPaymentDetail: String? = nil,
        isSubmitting: Bool = false,
        onResolve: (() -> Void)? = nil
    ) {
        self.title = title
        self.categoryAndDate = categoryAndDate
        self.statusText = statusText
        self.descriptionText = descriptionText
        self.linkedPaymentDetail = linkedPaymentDetail
        self.isSubmitting = isSubmitting
        self.onResolve = onResolve
    }

    public var body: some View {
        BaseCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                // Cabecera de incidencia con icono, título y chip de estado
                HStack(alignment: .center, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.roomie.sand)
                            .frame(width: 44, height: 44)

                        Image("shield_check")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .padding(1)
                            .frame(width: 20, height: 20)
                            .foregroundStyle(Color.roomie.warn)
                    }
                    .frame(width: 44, height: 44)

                    VStack(alignment: .leading, spacing: 0) {
                        Text(title)
                            .font(.dmSans(.semiBold, size: 14))
                            .lineSpacing(20 - 14)
                            .foregroundStyle(Color.roomie.ink)

                        Text(categoryAndDate)
                            .font(.dmSans(.regular, size: 12))
                            .lineSpacing(16 - 12)
                            .foregroundStyle(Color.roomie.mute)
                    }

                    Spacer()

                    Chip(
                        text: statusText,
                        color: Color.roomie.sand,
                        textColor: Color.roomie.ink.opacity(0.7)
                    )
                }

                if let descriptionText {
                    Text(descriptionText)
                        .font(.dmSans(.regular, size: 14))
                        .lineSpacing(20 - 14)
                        .foregroundStyle(Color.roomie.ink.opacity(0.75))

                    if let linkedPaymentDetail {
                        // Tarjeta interna de pago único vinculado
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 8) {
                                Image("payments_icon")
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                                    .padding(1)
                                    .frame(width: 16, height: 16)
                                    .foregroundStyle(Color.roomie.pine)

                                Text("payments.incident.linked_payment")
                                    .font(.dmSans(.semiBold, size: 14))
                                    .lineSpacing(20 - 14)
                                    .foregroundStyle(Color.roomie.pine)
                            }

                            Text(linkedPaymentDetail)
                                .font(.dmSans(.regular, size: 12))
                                .lineSpacing(16 - 12)
                                .foregroundStyle(Color.roomie.mute)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(Color.roomie.sand)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    } else {
                        Text("payments.incident.no_linked_payment")
                            .font(.dmSans(.semiBold, size: 12))
                            .lineSpacing(16 - 12)
                            .foregroundStyle(Color.roomie.ink.opacity(0.75))
                    }
                }

                if onResolve != nil {
                    BaseSimpleButton(text: "incidents.resolve") { isConfirming = true }
                        .formSubmitState(isEnabled: !isSubmitting, isSubmitting: isSubmitting)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .alert("incidents.resolve_title", isPresented: $isConfirming) {
            Button("common.cancel", role: .cancel) {}
            Button("incidents.resolve") { onResolve?() }
        } message: {
            Text("incidents.resolve_message \(title)")
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            PaymentIncidentItem(title: "Cristal roto", categoryAndDate: "Accidente · 8 jul", statusText: "Abierto", descriptionText: "Se rompió la ventana.", linkedPaymentDetail: "$1,200")
            PaymentIncidentItem(title: "Cristal roto", categoryAndDate: "Accidente · 8 jul", statusText: "Resuelto")
        }
        .padding()
    }
}
