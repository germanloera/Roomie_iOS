//
//  View+Header.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/30/26.
//

import SwiftUI

extension View {
    
    @ViewBuilder
    public func tabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        switch tab {
        case .map:
            mapTabModifier(config: config, tab: tab, router: router)
        case .list:
            listTabModifier(config: config, tab: tab, router: router)
        case .chat:
            chatTabModifier(config: config, tab: tab, router: router)
        case .notifications:
            notificationsTabModifier(config: config, tab: tab, router: router)
        case .profile:
            profileTabModifier(config: config, tab: tab, router: router)
        case .home:
            homeTabModifier(config: config, tab: tab, router: router)
        case .payments:
            paymentsTabModifier(config: config, tab: tab, router: router)
        case .roomies:
            roomiesTabModifier(config: config, tab: tab, router: router)
        }
    }
    
    @ViewBuilder
    public func mapTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top) {
                MapTop()
            }
    }

    @ViewBuilder
    public func listTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
    }

    @ViewBuilder
    public func chatTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Mensajes")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
    }

    @ViewBuilder
    public func notificationsTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Notificaciones")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        
                    } label: {
                        Text("notifications.mark_all_read")
                            .font(.dmSans(.semiBold, size: 12))
                            .foregroundStyle(Color.roomie.pine)
                            .multilineTextAlignment(.center)
                    }
                    .buttonStyle(.plain)
                }.hideBackgroundIfAvailable()
            }
    }

    @ViewBuilder
    public func profileTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        router.navigate(to: SettingsRoute.Settings())
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 40.0, height: 40.0)
                    }
                    .buttonStyle(.plain)
                }
            }
    }

    @ViewBuilder
    public func homeTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
    }

    @ViewBuilder
    public func paymentsTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
    }

    @ViewBuilder
    public func roomiesTabModifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
    }

   

    @ViewBuilder
    public func tabMoldifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        tabModifier(config: config, tab: tab, router: router)
    }

    @ViewBuilder
    public func header<Action: View>(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder action: () -> Action
    ) -> some View {
        self.navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.visible, for: .navigationBar)
            .screenFrame()
            .bg()
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: title, subTitle: subtitle)
                }

                ToolbarItem(placement: .confirmationAction) {
                    action()
                }
            }
    }

    @ViewBuilder
    public func header(
        title: String? = nil,
        subtitle: String? = nil
    ) -> some View {
        self.header(title: title, subtitle: subtitle) {
            EmptyView()
        }
    }
    
    
}
