//
//  View+NotificationsTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/8/26.
//

import SwiftUI

private struct NotificationsTabModifier: ViewModifier {
    @Environment(NotificationsViewModel.self) private var vm: NotificationsViewModel?

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: L10n.string("navigation.tab.notifications"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    if let vm, vm.unreadCount > 0 {
                        Button {
                            vm.markAllAsRead()
                        } label: {
                            Text("notifications.mark_all_read")
                                .font(.dmSans(.semiBold, size: 12))
                                .foregroundStyle(Color.roomie.pine)
                                .multilineTextAlignment(.center)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .hideBackgroundIfAvailable()
            }
    }
}

extension View {

    /// Título y botón de marcar todas de la bandeja.
    func notificationsToolbar() -> some View {
        modifier(NotificationsTabModifier())
    }

    @ViewBuilder
    public func notificationsTabModifier(
        config: ScreenConfig,
        tab: TabEnum,
        router: NavigationRouter
    ) -> some View {
        notificationsToolbar()
    }
}


