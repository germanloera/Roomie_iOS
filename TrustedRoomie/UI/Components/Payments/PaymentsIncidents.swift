//
//  PaymentsIncidents.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pestaña o listado que muestra la lista de incidencias registradas en la vivienda.
/// Equivalente en SwiftUI al composable `PaymentsIncidents` de Jetpack Compose (`ui.components.payments`).
public struct PaymentsIncidents: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    @Environment(PaymentsViewModel.self) private var vm: PaymentsViewModel?

    public init() {}

    public var body: some View {
        ScrollView(.vertical) {
            LazyVStack(alignment: .leading, spacing: 15) {
                if let vm {
                    if vm.canReport {
                        BaseSimpleButton(text: "payments.report_incident", systemIcon: "plus", onTap: vm.startIncident)
                    }

                    if vm.loadFailed {
                        Text("common.load_error")
                            .font(.dmSans(.regular, size: 14))
                            .foregroundStyle(Color.roomie.destructive)
                        BaseSimpleButton(text: "common.retry") { reload(vm) }
                    } else if !vm.hasLoaded {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else if vm.house.incidents.isEmpty {
                        Text("home.incidents.empty")
                            .font(.dmSans(.regular, size: 14))
                            .foregroundStyle(Color.roomie.mute)
                    }
                    ForEach(vm.house.incidents) { incident in
                        PaymentIncidentItem(
                            title: incident.title,
                            categoryAndDate: "\(incident.category.label) · \(incident.createdAt.shortSQLDate)",
                            statusText: incident.status.label,
                            descriptionText: incident.description,
                            linkedPaymentDetail: linkedPayment(of: incident),
                            isSubmitting: vm.isSubmitting,
                            onResolve: vm.canResolve(incident) ? { Task { await vm.resolve(incident) } } : nil
                        )
                    }
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .scrollIndicators(.hidden)
        .contentMargins(.top, 10, for: .scrollContent)  // Removes default scroll content margin
        .ignoresSafeArea(.container, edges: .top)
        .refreshable {
            // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
            await Task { await vm?.refresh() }.value
        }
        .onAppear {
            if let vm { reload(vm) }
        }
    }

    private func reload(_ vm: PaymentsViewModel) {
        guard !vm.isLoading else { return }
        Task { await vm.refresh() }
    }

    private func linkedPayment(of incident: Incident) -> String? {
        guard let amount = incident.amount, incident.paymentMode != .ninguno else { return nil }
        return [amount.currencyText(nil), incident.dueDate.map { L10n.Home.paymentDue($0.shortSQLDate) }]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        PaymentsIncidents()
            .environment(PaymentsViewModel())
            .padding(.horizontal)
    }
}
