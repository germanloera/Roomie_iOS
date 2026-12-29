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
    private let onShowPlanner: () -> Void
    private let onShowRoomies: () -> Void

    public init(
        id: Int = -1,
        onShowIncidents: @escaping () -> Void = {},
        onShowPayments: @escaping () -> Void = {},
        onShowPlanner: @escaping () -> Void = {},
        onShowRoomies: @escaping () -> Void = {}
    ) {
        self.id = id
        self.onShowIncidents = onShowIncidents
        self.onShowPayments = onShowPayments
        self.onShowPlanner = onShowPlanner
        self.onShowRoomies = onShowRoomies
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            HomeTabHeader(
                id: id,
                userName: vm.state.user?.displayName ?? ""
            )

            if vm.loadFailed {
                Text("common.load_error")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.destructive)
                BaseSimpleButton(text: "common.retry") { Task { await vm.refresh() } }
                    .disabled(vm.isLoading)
                    .padding(.vertical, 8)
            }

            if vm.hasLoaded {
                HomeTabContent(
                    state: vm.state,
                    onShowIncidents: onShowIncidents,
                    onShowPayments: onShowPayments,
                    onShowPlanner: onShowPlanner,
                    onShowRoomies: onShowRoomies,
                    onTaskDone: { task, done in Task { await vm.setDone(task, done) } }
                )
                    .refreshable {
                        await vm.refresh()
                    }
            } else if !vm.loadFailed {
                LoadingScreen()
            }
        }
        .errorAlert($vm.errorMessage)
        .task {
            vm.startObservingSession()
        }
        .onAppear {
            // Al volver de otra pantalla los datos pudieron cambiar, por ejemplo al enviar una invitación.
            guard vm.hasLoaded || vm.loadFailed, !vm.isLoading else { return }
            Task { await vm.refresh() }
        }
        .onChange(of: paymentsVM?.house.incidents) {
            // Un incidente pudo guardarse cuando Inicio ya estaba a la vista.
            guard vm.hasLoaded || vm.loadFailed else { return }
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
    var onShowPlanner: () -> Void = {}
    var onShowRoomies: () -> Void = {}
    var onTaskDone: (HouseTask, Bool) -> Void = { _, _ in }
    @Environment(RoomiesViewModel.self) private var roomiesVM: RoomiesViewModel?

    private let previewCount = 2

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let property = roomiesVM?.property {
                    houseRow(property)
                }

                PaymentSummaryView(
                    summary: state.summary,
                    currency: state.listing?.currency,
                    onReview: onShowPayments
                )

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
                        totalAmount: payment.totalAmount.currencyText(state.listing?.currency)
                    )
                }

                RoomieSectionHeader(text: "home.section.floor_tasks", rightText: "common.view_all", onTap: onShowPlanner)

                if state.uncompletedTasks.isEmpty {
                    emptyText("home.tasks.empty")
                }
                ForEach(state.uncompletedTasks.prefix(previewCount)) { task in
                    TaskItem(
                        title: task.title,
                        time: task.users?.displayName ?? "",
                        isChecked: task.done,
                        onChange: { onTaskDone(task, $0) }
                    )
                }

                RoomieSectionHeader(text: "home.section.upcoming_events", rightText: "navigation.tab.planner", onTap: onShowPlanner)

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

    private func houseRow(_ property: PropertySummary) -> some View {
        let members = roomiesVM?.members ?? []
        return Button(action: onShowRoomies) {
            HStack(spacing: 8) {
                Image(systemName: "house")
                    .foregroundStyle(Color.roomie.pine)
                    .accessibilityHidden(true)
                Text(verbatim: property.name)
                    .roomieFont(.captionStrong)
                    .foregroundStyle(Color.roomie.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !members.isEmpty {
                    Text(L10n.Roomies.membersCount(members.count))
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                Image(systemName: "chevron.right")
                    .font(.footnote)
                    .foregroundStyle(Color.roomie.mute)
                    .accessibilityHidden(true)
            }
            .flatRow()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func emptyText(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .roomieFont(.body)
            .foregroundStyle(Color.roomie.mute)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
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
