//
//  LeavingRequestNotification.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Solicitud de salida abierta: motivo, fecha, estado y las acciones que le corresponden al usuario.
/// Equivalente en SwiftUI al composable `LeavingRequestNotification` de Jetpack Compose (`ui.components.roomies`).
struct LeavingRequestNotification: View {
    let request: ExitRequest
    /// Inquilino que sale. Nil si es el propio usuario.
    var name: String?
    let actions: [ExitAction]
    let isTitular: Bool
    /// Lo que aún no avisa quien sale.
    var debt = 0.0
    var isSubmitting = false
    /// La fecha solo cuenta cuando acepta el titular.
    let onAction: (ExitAction, Date?) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var date: Date?
    @State private var isConfirming = false

    private var choosesDate: Bool { isTitular && actions.contains(.accept) }

    var body: some View {
        // Con letra de accesibilidad los botones no caben lado a lado.
        let buttons = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.ink)

                if let name, !name.isEmpty {
                    Text(verbatim: name)
                        .roomieFont(.captionStrong)
                        .foregroundStyle(Color.roomie.ink)
                }

                Group {
                    Text("bottomsheet.notify_leave.reason \(request.reason)")
                    if let proposedDate = request.proposedDate {
                        Text("roomies.exit.date \(proposedDate.longSQLDate)")
                    }
                    Text(status)
                }
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.mute)

                if debt > 0 {
                    Text(debtText)
                        .roomieFont(.captionStrong)
                        .foregroundStyle(Color.roomie.ink)
                }
            }
            .accessibilityElement(children: .combine)

            if choosesDate {
                FutureDatePicker(label: "roomies.exit.date_label", date: $date)
                    .disabled(isSubmitting)
            }

            if !actions.isEmpty {
                buttons {
                    ForEach(actions, id: \.self) { action in
                        button(action)
                    }
                }
                .formSubmitState(isEnabled: !isSubmitting, isSubmitting: isSubmitting)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.roomie.card, in: RoomieShapes.medium)
        .overlay { RoomieShapes.medium.strokeBorder(Color.roomie.line, lineWidth: 1) }
        .alert("roomies.exit.complete_title", isPresented: $isConfirming) {
            Button("common.cancel", role: .cancel) {}
            Button("roomies.exit.complete", role: .destructive) { onAction(.complete, date) }
        } message: {
            let message = L10n.string(isTitular ? "roomies.exit.complete_message_titular" : "roomies.exit.complete_message")
            Text(debt > 0 ? "\(debtText) \(message)" : message)
        }
    }

    /// Con el borde blanco de siempre, los botones no se distinguen de la tarjeta en claro.
    @ViewBuilder
    private func button(_ action: ExitAction) -> some View {
        switch action {
        case .accept:
            BaseSimpleButton(text: "roomies.exit.accept", borderColor: Color.roomie.line) { onAction(.accept, date) }
                .formSubmitState(isEnabled: !choosesDate || date?.isTodayOrLater == true, isSubmitting: false)
        case .reject:
            BaseSimpleButton(text: "roomies.exit.reject", textColor: Color.roomie.error, borderColor: Color.roomie.line) { onAction(.reject, date) }
        case .cancel:
            BaseSimpleButton(text: "roomies.exit.cancel", textColor: Color.roomie.error, borderColor: Color.roomie.line) { onAction(.cancel, date) }
        case .complete:
            BaseSimpleButton(text: "roomies.exit.complete", borderColor: Color.roomie.line) { isConfirming = true }
        }
    }

    private var debtText: String {
        let amount = debt.currencyText(nil)
        return isTitular ? L10n.Roomies.exitDebtTitular(amount) : L10n.Roomies.exitDebt(amount)
    }

    private var title: LocalizedStringKey {
        if request.status == .acordada { return "roomies.exit.agreed_title" }
        return actions.contains(.cancel) ? "roomies.leaving_request.sent_title" : "roomies.exit.received_title"
    }

    private var status: LocalizedStringKey {
        if request.status == .acordada {
            return actions.contains(.complete) ? "roomies.exit.status_ready" : "roomies.exit.status_agreed"
        }
        if actions.contains(.cancel) {
            return isTitular ? "roomies.exit.status_waiting_tenant" : "roomies.leaving_request.sent_subtitle"
        }
        if isTitular { return "roomies.exit.status_titular_answers" }
        return actions.contains(.accept) ? "roomies.exit.status_tenant_answers" : "roomies.exit.status_no_date"
    }
}

#Preview {
    VStack(spacing: 16) {
        LeavingRequestNotification(
            request: ExitRequest(id: "1", reason: "Trabajo"),
            name: "Diego Fernández",
            actions: [.accept, .reject],
            isTitular: true
        ) { _, _ in }
        LeavingRequestNotification(
            request: ExitRequest(id: "2", reason: "Trabajo", proposedDate: "2027-01-15", status: .acordada),
            actions: [.complete],
            isTitular: false
        ) { _, _ in }
    }
    .padding()
}
