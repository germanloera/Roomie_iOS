//
//  PaymentsIncidents.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Incidentes de la casa, primero los abiertos. Se reportan con el "+" del encabezado.
/// Equivalente en SwiftUI al composable `PaymentsIncidents` de Jetpack Compose (`ui.components.payments`).
struct PaymentsIncidents: View {
    let vm: PaymentsViewModel

    var body: some View {
        PaymentsSection(vm: vm, errorText: "incidents.load_error", topIds: Set(vm.house.incidents.map(\.id))) {
            if vm.house.incidents.isEmpty {
                PaymentsEmptyText(text: "home.incidents.empty")
            } else {
                DashboardGrid {} blocks: {
                    ForEach(vm.incidents) { incident in
                        PaymentIncidentItem(
                            title: incident.title,
                            categoryAndDate: "\(incident.category.label) · \(incident.createdAt.shortSQLDate)",
                            descriptionText: incident.description,
                            isOpen: incident.status == .abierto,
                            linkedPayment: linkedPayment(of: incident),
                            onResolve: vm.canResolve(incident) ? { vm.startResolve(incident) } : nil
                        )
                    }
                }
            }
        }
    }

    private func linkedPayment(of incident: Incident) -> String? {
        guard let amount = incident.amount?.currencyText(nil), incident.paymentMode != .ninguno else { return nil }
        return incident.dueDate.map { L10n.Payments.amountDue(amount, $0.shortSQLDate) } ?? amount
    }
}
