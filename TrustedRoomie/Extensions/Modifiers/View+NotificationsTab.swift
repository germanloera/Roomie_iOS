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
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Notificaciones")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        vm?.markAllAsRead()
                    } label: {
                        Text("notifications.mark_all_read")
                            .font(.dmSans(.semiBold, size: 12))
                            .foregroundStyle(Color.roomie.pine)
                            .multilineTextAlignment(.center)
                    }
                    .buttonStyle(.plain)
                }
                .hideBackgroundIfAvailable()
            }
    }
}

extension View {
    
    @ViewBuilder
    public func notificationsTabModifier(
        config: ScreenConfig,
        tab: TabEnum,
        router: NavigationRouter
    ) -> some View {
        self.modifier(NotificationsTabModifier())
    }
}


