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
    @Environment(PaymentsViewModel.self) private var paymentsVM: PaymentsViewModel?
    @State private var vm = HomeViewModel()

    public var id: Int = -1

    private let onShowIncidents: () -> Void
    private let onShowPayments: () -> Void
    private let onShowTasks: () -> Void

    public init(
        id: Int = -1,
        onShowIncidents: @escaping () -> Void = {},
        onShowPayments: @escaping () -> Void = {},
        onShowTasks: @escaping () -> Void = {}
    ) {
        self.id = id
        self.onShowIncidents = onShowIncidents
        self.onShowPayments = onShowPayments
        self.onShowTasks = onShowTasks
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            HomeTabHeader(
                id: id,
                userName: vm.state.user?.displayName ?? "",
                listingTitle: vm.state.listing?.title ?? ""
            )

            if vm.hasLoaded {
                HomeTabContent(
                    state: vm.state,
                    onShowIncidents: onShowIncidents,
                    onShowPayments: onShowPayments,
                    onShowTasks: onShowTasks
                )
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
        .onAppear {
            // Al volver de otra pantalla los datos pudieron cambiar, por ejemplo al enviar una invitación.
            guard vm.hasLoaded, !vm.isLoading else { return }
            Task { await vm.refresh() }
        }
        .onChange(of: paymentsVM?.house.incidents) {
            // Un incidente pudo guardarse cuando Inicio ya estaba a la vista.
            guard vm.hasLoaded else { return }
            Task { await vm.refresh() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .listingsChanged)) { _ in Task { await vm.refresh() } }
    }
}

/// Contenido del Home tab: invitaciones, incidentes, pagos, tareas y eventos.
struct HomeTabContent: View {
    var state: HomeUiState
    var onShowIncidents: () -> Void = {}
    var onShowPayments: () -> Void = {}
    var onShowTasks: () -> Void = {}

    private let previewCount = 2

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                if state.user?.role == .leaseholder {
                    HomeGreenHeaderCard(
                        amount: state.collectedThisMonth.currencyText(state.listing?.currency),
                        subtitle: LocalizedText(verbatim: L10n.Home.pendingConfirmations(state.pendingConfirmations))
                    )
                }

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
                        chipText: invitation.status.label
                    )
                }

                RoomieSectionHeader(text: "home.section.incidents", rightText: "common.view_all", onTap: onShowIncidents)

                if state.incidents.isEmpty {
                    emptyText("home.incidents.empty")
                }
                ForEach(state.incidents.prefix(previewCount)) { incident in
                    PaymentIncidentItem(
                        title: incident.title,
                        categoryAndDate: "\(incident.category.label) · \(incident.createdAt.shortSQLDate)",
                        statusText: incident.status.label
                    )
                }

                RoomieSectionHeader(text: "home.section.pending_payments", rightText: "common.view_all", onTap: onShowPayments)

                if state.pendingPayments.isEmpty {
                    emptyText("home.payments.empty")
                }
                ForEach(state.pendingPayments.prefix(previewCount)) { payment in
                    PaymentPaymentsItem(
                        title: payment.name,
                        dueDate: L10n.Home.paymentDue(payment.dueDate.shortSQLDate),
                        totalAmount: payment.totalAmount.currencyText(state.listing?.currency),
                        showUserDetail: false
                    )
                }

                RoomieSectionHeader(text: "home.section.floor_tasks", rightText: "common.view_all", onTap: onShowTasks)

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
                        time: event.eventTime.shortTime,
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
