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
    private let onShowEvents: () -> Void
    private let onShowRoomies: () -> Void

    public init(
        id: Int = -1,
        onShowIncidents: @escaping () -> Void = {},
        onShowPayments: @escaping () -> Void = {},
        onShowTasks: @escaping () -> Void = {},
        onShowEvents: @escaping () -> Void = {},
        onShowRoomies: @escaping () -> Void = {}
    ) {
        self.id = id
        self.onShowIncidents = onShowIncidents
        self.onShowPayments = onShowPayments
        self.onShowTasks = onShowTasks
        self.onShowEvents = onShowEvents
        self.onShowRoomies = onShowRoomies
    }

    public var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            HomeTabHeader(
                id: id,
                userName: vm.state.user?.displayName ?? ""
            )

            // Fuera de la lista: al recargar, el aviso queda a la vista y los datos también.
            if vm.loadFailed {
                LoadErrorNotice(spacing: 8) { await vm.refresh() }
                    .disabled(vm.isLoading)
                    .padding(.bottom, 8)
            }

            if vm.hasLoaded {
                HomeDashboard(
                    state: vm.state,
                    onShowIncidents: onShowIncidents,
                    onShowPayments: onShowPayments,
                    onShowTasks: onShowTasks,
                    onShowEvents: onShowEvents,
                    onShowRoomies: onShowRoomies,
                    onShowListing: { router?.navigate(to: HomeRoute.ListingById(id: $0)) },
                    onManageListings: { router?.navigate(to: HomeRoute.ManageListings) },
                    onTaskDone: { task, done in Task { await vm.setDone(task, done) } }
                )
                    .refreshable {
                        await vm.refresh()
                    }
            } else if !vm.loadFailed {
                ScrollView {
                    DashboardSkeleton(loadingText: L10n.string("home.loading"))
                }
                .scrollDisabled(true)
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

/// Qué bloques ve cada rol y en qué orden: primero el dinero, luego lo urgente y al final la casa.
struct HomeDashboard: View {
    var state: HomeUiState
    var onShowIncidents: () -> Void = {}
    var onShowPayments: () -> Void = {}
    var onShowTasks: () -> Void = {}
    var onShowEvents: () -> Void = {}
    var onShowRoomies: () -> Void = {}
    var onShowListing: (String) -> Void = { _ in }
    var onManageListings: () -> Void = {}
    var onTaskDone: (HouseTask, Bool) -> Void = { _, _ in }

    var body: some View {
        ScrollView {
            DashboardGrid {
                hero
            } blocks: {
                lateRentAlert
                overdueAlert
                incidentsAlert
                if state.isTitular {
                    balancesSection
                    invitationsSection
                }
                paymentsSection
                tasksSection
                eventsSection
                houseSection
            }
        }
        .scrollIndicators(.hidden)
    }
}

private func previewState(_ role: OccupantRoleEnum) -> HomeUiState {
    let today = Date.now.sqlDay
    return HomeUiState(
        user: User(id: role == .leaseholder ? "l" : "t"),
        occupancyRole: role,
        listing: role == .leaseholder ? Listing(id: "1", title: "Habitación amueblada") : nil,
        upcomingEvents: [Event(id: "1", title: "Junta de la casa", eventDate: today, eventTime: "18:30:00")],
        uncompletedTasks: [
            HouseTask(id: "1", title: "Sacar la basura", assignedToUserId: "t", users: User(name: "Diego")),
            HouseTask(id: "2", title: "Regar las plantas", assignedToUserId: "l", done: true, users: User(name: "Mariana"))
        ],
        upcomingPayments: [
            SharedPayment(id: "1", name: "Renta", totalAmount: 6200, dueDate: "2026-01-05", rentMonth: "2026-01-01", rentIssued: true),
            SharedPayment(id: "2", name: "Internet", totalAmount: 599, dueDate: today)
        ],
        incidents: [Incident(id: "1", title: "Cristal roto")],
        invitations: [Invitation(id: "1", proposedMoveInDate: today, users: User(name: "Luis"))],
        shares: [
            SharedPaymentShare(id: "1", sharedPaymentId: "1", userId: "t", amount: 3100, status: .pendiente),
            SharedPaymentShare(id: "2", sharedPaymentId: "2", userId: "t", amount: 299.5, status: .faltaTitular)
        ],
        occupants: [
            HouseOccupant(id: "1", userId: "l", role: .leaseholder, user: OccupantUser(name: "Mariana")),
            HouseOccupant(id: "2", userId: "t", user: OccupantUser(name: "Diego"))
        ]
    )
}

#Preview("Titular") {
    HomeDashboard(state: previewState(.leaseholder)).screenFrame().bg()
}

#Preview("Inquilino") {
    HomeDashboard(state: previewState(.tenant)).screenFrame().bg()
}

#Preview("Sin datos") {
    HomeDashboard(state: HomeUiState(occupancyRole: .leaseholder)).screenFrame().bg()
}
