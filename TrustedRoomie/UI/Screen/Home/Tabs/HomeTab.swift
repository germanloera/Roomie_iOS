//
//  HomeTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

@MainActor
public struct HomeTab: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var vm = HomeViewModel()

    public var id: Int = -1

    public init(id: Int = -1) {
        self.id = id
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            HomeTabHeader(
                id: id,
                userName: vm.state.user?.displayName ?? "",
                listingTitle: vm.state.listing?.title ?? ""
            )

            if vm.hasLoaded {
                HomeTabContent(state: vm.state)
                    .refreshable {
                        await vm.refresh()
                    }
            } else {
                LoadingScreen()
            }
        }
        .task {
            vm.startObservingSession()
        }
    }
}

/// Contenido del Home tab: invitaciones, incidentes, pagos, tareas y eventos.
struct HomeTabContent: View {
    var state: HomeUiState

    private let previewCount = 2

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                HomeGreenHeaderCard()

                RoomieSectionHeader(text: "home.section.invitations")

                if state.invitations.isEmpty {
                    emptyText("home.invitations.empty")
                }
                ForEach(state.invitations) { invitation in
                    let name = invitation.users?.displayName ?? ""
                    RoomieListItem(
                        initial: name.initials(),
                        name: name,
                        sinceDate: L10n.Home.moveIn(invitation.proposedMoveInDate.shortSQLDate),
                        chipText: statusText(invitation.status)
                    )
                }

                RoomieSectionHeader(text: "home.section.incidents", rightText: "common.view_all") {
                    //router?.navigate(to: Hashable)
                }

                if state.incidents.isEmpty {
                    emptyText("home.incidents.empty")
                }
                ForEach(state.incidents.prefix(previewCount)) { incident in
                    PaymentIncidentItem(
                        title: incident.title,
                        categoryAndDate: "\(incident.category.rawValue) · \(incident.createdAt.shortSQLDate)",
                        statusText: statusText(incident.status),
                        showDescription: false
                    )
                }

                RoomieSectionHeader(text: "home.section.pending_payments", rightText: "common.view_all") {
                    // Navegación o filtro a pagos
                }

                if state.upcomingPayments.isEmpty {
                    emptyText("home.payments.empty")
                }
                ForEach(state.upcomingPayments.prefix(previewCount)) { payment in
                    PaymentPaymentsItem(
                        title: payment.name,
                        dueDate: L10n.Home.paymentDue(payment.dueDate.shortSQLDate),
                        totalAmount: amountText(payment.totalAmount),
                        showUserDetail: false
                    )
                }

                RoomieSectionHeader(text: "home.section.floor_tasks", rightText: "common.view_all") {
                    // Navegación o filtro a tareas
                }

                if state.uncompletedTasks.isEmpty {
                    emptyText("home.tasks.empty")
                }
                ForEach(state.uncompletedTasks.prefix(previewCount)) { task in
                    TaskItem(
                        title: task.title,
                        time: task.users?.displayName ?? "",
                        isChecked: task.done,
                        readOnly: true
                    )
                }

                RoomieSectionHeader(text: "home.section.upcoming_events")

                if state.upcomingEvents.isEmpty {
                    emptyText("planner.events.empty")
                }
                ForEach(state.upcomingEvents) { event in
                    EventItem(
                        dateText: event.eventDate.shortSQLDate,
                        title: event.title,
                        time: event.eventTime,
                        readOnly: true
                    )
                }
            }
            .padding(.bottom, 20)

        }
        .scrollIndicators(.hidden)
    }

    private func emptyText(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.dmSans(.regular, size: 14))
            .foregroundStyle(Color.roomie.mute)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func amountText(_ amount: Double) -> String {
        let currency = state.listing?.currency ?? ""
        let decimals = amount == amount.rounded() ? 0 : 2
        return amount.formatted(
            .currency(code: currency.isEmpty ? "MXN" : currency)
            .presentation(.narrow)
            .precision(.fractionLength(decimals))
        )
    }

    private func statusText(_ status: InvitationStatusEnum) -> String {
        switch status {
        case .pendiente: L10n.string("home.invitation.pending")
        case .aceptada: L10n.string("home.invitation.accepted")
        case .rechazada: L10n.string("home.invitation.rejected")
        }
    }

    private func statusText(_ status: IncidentStatusEnum) -> String {
        switch status {
        case .abierto: L10n.string("home.incident.open")
        case .resuelto: L10n.string("home.incident.resolved")
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        HomeTabContent(
            state: HomeUiState(
                uncompletedTasks: [HouseTask(id: "1", title: "Sacar la basura", users: User(name: "Mariana"))],
                upcomingPayments: [SharedPayment(id: "1", name: "Internet", totalAmount: 599, dueDate: "2026-12-28")]
            )
        )
        .padding()
    }
}
