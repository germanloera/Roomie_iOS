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
    var isSubmitting = false
    /// La fecha solo cuenta cuando acepta el titular.
    let onAction: (ExitAction, Date) -> Void

    @State private var date = Date.now
    @State private var isConfirming = false

    private var choosesDate: Bool { isTitular && actions.contains(.accept) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.dmSans(.semiBold, size: 14))
                    .foregroundStyle(Color.roomie.ink)

                if let name, !name.isEmpty {
                    Text(verbatim: name)
                        .font(.dmSans(.semiBold, size: 12))
                        .foregroundStyle(Color.roomie.ink)
                }

                Group {
                    Text("bottomsheet.notify_leave.reason \(request.reason)")
                    if let proposedDate = request.proposedDate {
                        Text("roomies.exit.date \(proposedDate.longSQLDate)")
                    }
                    Text(status)
                }
                .font(.dmSans(.regular, size: 12))
                .foregroundStyle(Color.roomie.mute)
            }
            .accessibilityElement(children: .combine)

            if choosesDate {
                FutureDatePicker(label: "roomies.exit.date_label", date: $date)
                    .disabled(isSubmitting)
            }

            if !actions.isEmpty {
                HStack(spacing: 12) {
                    ForEach(actions, id: \.self) { action in
                        button(action)
                    }
                }
                .formSubmitState(isEnabled: !isSubmitting, isSubmitting: isSubmitting)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.roomie.leavingRequestBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.roomie.leavingRequestBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .alert("roomies.exit.complete_title", isPresented: $isConfirming) {
            Button("common.cancel", role: .cancel) {}
            Button("roomies.exit.complete", role: .destructive) { onAction(.complete, date) }
        } message: {
            Text(isTitular ? "roomies.exit.complete_message_titular" : "roomies.exit.complete_message")
        }
    }

    @ViewBuilder
    private func button(_ action: ExitAction) -> some View {
        switch action {
        case .accept:
            BaseSimpleButton(text: "roomies.exit.accept") { onAction(.accept, date) }
        case .reject:
            BaseSimpleButton(text: "roomies.exit.reject", textColor: Color.roomie.error) { onAction(.reject, date) }
        case .cancel:
            BaseSimpleButton(text: "roomies.exit.cancel", textColor: Color.roomie.error) { onAction(.cancel, date) }
        case .complete:
            BaseSimpleButton(text: "roomies.exit.complete") { isConfirming = true }
        }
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
