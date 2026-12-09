//
//  NotificationsTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pestaña principal de notificaciones y avisos del usuario dentro del Home.
/// Equivalente en SwiftUI al composable `NotificationsTab` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct NotificationsTab: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(NotificationsViewModel.self) private var vm: NotificationsViewModel?
    @State private var profileVM = ProfileViewModel()


    public var body: some View {
        NotificationsTabContent(

        ).screenFrame().bg()
            .onAppear{
                
                Task{
                    
                    await self.profileVM.refreshUser()
                    if let userid = profileVM.user.id{
                        vm?.updateNotifications(userId: userid)
                    }
                    
                }
                
            }
    }
}

/// Contenido visual de la pestaña de notificaciones con encabezado, acción de marcar leídas y lista de avisos.
/// Equivalente en SwiftUI al contenido interno de `NotificationsTab` de Jetpack Compose.
public struct NotificationsTabContent: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(NotificationsViewModel.self) private var vm: NotificationsViewModel?
    public var notificationCount: Int
    public var onMarkAllAsRead: (() -> Void)?
    public var onNotificationTap: ((Int) -> Void)?

    public init(
   
        notificationCount: Int = 10,
        onMarkAllAsRead: (() -> Void)? = nil,
        onNotificationTap: ((Int) -> Void)? = nil
    ) {
     
        self.notificationCount = notificationCount
        self.onMarkAllAsRead = onMarkAllAsRead
        self.onNotificationTap = onNotificationTap
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Encabezado con título, acción y descripció

            // Lista de notificaciones
            if let notifications = vm?.notifications {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(notifications.enumerated(), id: \.element.id) { index, item in
                            NotificationItemCard(
                                onTap: {
                                    vm?.markAsRead(id: item.id)
                                    
                                    if let onNotificationTap {
                                        onNotificationTap(index)
                                    } else {
                                        
                                        // router?.navigate(to: AppDestinations.Messages) // Ruta pendiente en NavigationRouter
                                    }
                                }
                            )
                        }
                    }
                    .padding(.bottom, 20)
                }
                .scrollIndicators(.hidden)
            }
        }
    }
}
