//
//  HomeTabs.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

public struct HomeTabs: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter
    
    @Environment(NotificationsViewModel.self) private var notificationsVM: NotificationsViewModel?
    @Environment(RoomiesViewModel.self) private var roomiesVM: RoomiesViewModel?
    @Environment(PaymentsViewModel.self) private var paymentsVM: PaymentsViewModel?
    private let notificationRouter = NotificationRouter.shared

    @State private var selection: Int
    @Binding private var isGuestInProfile: Bool
    @State private var tab: TabEnum = .map
    @State private var plannerSection = PlannerDestination.tasks
    private var currentUserType: UserRole

    public init(userType: UserRole, isGuestInProfile: Binding<Bool>) {
        currentUserType = userType
        _isGuestInProfile = isGuestInProfile
        _selection = State(initialValue: Self.initialTab(for: userType, fromProfile: isGuestInProfile.wrappedValue))
    }

    /// Quien inicia sesión desde Perfil se queda en Perfil; los demás empiezan en la primera pestaña.
    static func initialTab(for role: UserRole, fromProfile: Bool) -> Int {
        guard fromProfile else { return 0 }
        return switch role {
        case .new: 0
        case .registered: HomeTabsRegistered.profile.id
        case .tenant, .leaseholder: HomeTabsTenantLeaseholder.profile.id
        }
    }

    public var body: some View {
        // El contenedor conserva su identidad al cambiar de rol; las ramas del `switch` no.
        ZStack {
            tabs
        }
        .onChange(of: currentUserType) {
            // Los ids significan otra cosa según el rol: 3 es Perfil para REGISTERED y Roomies para LEASEHOLDER.
            selection = 0
            openRequestedTab()
        }
        .onChange(of: notificationRouter.requestedTab, initial: true) {
            openRequestedTab()
        }
    }

    /// Pestaña pedida por un aviso. Se ignora si es de otro rol.
    private func openRequestedTab() {
        guard let request = notificationRouter.takeRequestedTab(for: currentUserType) else { return }
        selection = request.index
        // Si la pestaña ya estaba a la vista, no vuelve a aparecer ni se recarga sola.
        guard currentUserType != .registered else { return }
        switch request.index {
        case HomeTabsTenantLeaseholder.roomies.id: Task { await roomiesVM?.refresh() }
        case HomeTabsTenantLeaseholder.payments.id:
            paymentsVM?.section = request.section
            Task { await paymentsVM?.refresh() }
        default: break
        }
    }

    private func showPayments(_ section: PaymentsDestination) {
        paymentsVM?.section = section
        selection = HomeTabsTenantLeaseholder.payments.id
    }

    private func showPlanner(_ section: PlannerDestination) {
        plannerSection = section
        selection = HomeTabsTenantLeaseholder.planner.id
    }

    @ViewBuilder
    private var tabs: some View {

        switch currentUserType {
        case .new:

            TabView(selection: $selection) {
                let items = HomeTabsUnregistered.asList()
                ForEach(items) { item in
                    Tab(item.text, systemImage: item.iconName, value: item.id) {
                        switch item.id {
                        case HomeTabsUnregistered.explore.id:
                            ExploreTab()
                        case HomeTabsUnregistered.profile.id:
                            ProfileTab().screenSetup(config: ScreenConfig())
                        default: EmptyView()

                        }
                    }
                }
            }
            .onChange(of: selection, initial: true) {
                isGuestInProfile = selection == HomeTabsUnregistered.profile.id
            }

        case .registered:
            TabView(selection: $selection) {
                let items = HomeTabsRegistered.asList()
                ForEach(items) { item in
                    Tab(item.text, systemImage: item.iconName, value: item.id) {
                        switch item.id {
                        case HomeTabsRegistered.explore.id:
                            ExploreTab()
                        case HomeTabsRegistered.chats.id:
                            ChatTab().screenFrame().bg()
                        case HomeTabsRegistered.notifications.id:
                            NotificationsTab()
                        case HomeTabsRegistered.profile.id:
                            ProfileTab(id: item.id).screenFrame().bg()
                        default: EmptyView()

                        }
                    }
                    .badge(item.id == HomeTabsRegistered.notifications.id ? notificationsVM?.unreadCount ?? 0 : 0)
                }
            }
           .tabMoldifier(config: ScreenConfig(), tab: self.tab, router: router)
            .onChange(of: selection, initial: true){oldTab, newTab in
                switch  newTab {
                case HomeTabsRegistered.explore.id:
                    tab = .map
                case HomeTabsRegistered.chats.id:
                    tab = .chat
                case HomeTabsRegistered.notifications.id:
                    tab = .notifications
                case HomeTabsRegistered.profile.id:
                    tab = .profile
                default:
                    tab = .map
                }
                
                }

        case .tenant, .leaseholder:

            TabView(selection: $selection) {
                let items = HomeTabsTenantLeaseholder.asList()
                ForEach(items) { item in
                    Tab(item.text, systemImage: item.iconName, value: item.id) {
                        switch item.id {
                        case HomeTabsTenantLeaseholder.home.id:
                            HomeTab(
                                id: item.id,
                                onShowIncidents: { showPayments(.incidents) },
                                onShowPayments: { showPayments(.services) },
                                onShowTasks: { showPlanner(.tasks) },
                                onShowEvents: { showPlanner(.events) },
                                onShowRoomies: { selection = HomeTabsTenantLeaseholder.roomies.id }
                            ).screenFrame().bg()
                        case HomeTabsTenantLeaseholder.payments.id:
                            PaymentsScreen(id: item.id).screenFrame().bg()
                        case HomeTabsTenantLeaseholder.planner.id:
                            PlannerScreen(id: item.id, section: $plannerSection).screenFrame().bg()
                        case HomeTabsTenantLeaseholder.roomies.id:
                            RoomiesTab(id: item.id).screenFrame().bg()
                        case HomeTabsTenantLeaseholder.profile.id:
                            ProfileTab(id: item.id).screenSetup(config: ScreenConfig())
                        default: EmptyView()

                        }
                    }
                }
            }
                .toolbarVisibility(.hidden, for: .navigationBar)

        }
    }
}
