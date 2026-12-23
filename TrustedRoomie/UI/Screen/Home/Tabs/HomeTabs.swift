//
//  HomeTabs.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

public struct HomeTabs: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter
    
    @State private var notificationsVM = NotificationsViewModel()

    @State private var selection: Int = 0
    @State private var tab: TabEnum = .map
    private var currentUserType: UserRole

    public init(userType: UserRole) {
        currentUserType = userType
    }

    public var body: some View {
        // El contenedor conserva su identidad al cambiar de rol; las ramas del `switch` no.
        ZStack {
            tabs
        }
        .onChange(of: currentUserType) {
            // Los ids significan otra cosa según el rol: 3 es Perfil para REGISTERED y Roomies para LEASEHOLDER.
            selection = 0
        }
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
                }
            }
           .tabMoldifier(config: ScreenConfig(), tab: self.tab, router: router)
           .environment(notificationsVM)
            .onChange(of: selection){oldTab, newTab in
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
                        case HomeTabsTenantLeaseholder.home.id: HomeTab(id: item.id).bg()
                        case HomeTabsTenantLeaseholder.payments.id:
                            PaymentsScreen(id: item.id).bg().screenFrame()
                        case HomeTabsTenantLeaseholder.planner.id:
                            PlannerScreen(id: item.id).bg().screenFrame()
                        case HomeTabsTenantLeaseholder.roomies.id:
                            RoomiesTab(id: item.id).bg().screenFrame()
                        case HomeTabsTenantLeaseholder.profile.id:
                            ProfileTab(id: item.id).screenSetup(config: ScreenConfig())
                        default: EmptyView()

                        }
                    }
                }
            }.screenFrame().bg()
                .toolbarVisibility(.hidden, for: .navigationBar)

        }
    }
}
