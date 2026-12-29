//
//  AppNavHost.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/**
 * NavHost principal de la aplicación.
 *
 * Configura la pila de navegación raíz y registra los grafos `HomeGraph`, `LoginGraph` y `SettingsGraph`.
 * Inyecta las instancias observables de permisos, ubicación y selector de archivos en el environment.
 */
public struct AppNavHost: View {
    @State private var router = NavigationRouter()
    /// Compartido entre la tab Roomies y sus pantallas de salida y reseña, que se abren desde este NavigationStack.
    @State private var roomiesViewModel = RoomiesViewModel()
    /// Aquí para que un aviso que abre Pagos pueda recargarlo.
    @State private var paymentsViewModel = PaymentsViewModel()
    /// Compartido entre la pestaña, la campana y la pantalla de avisos.
    @State private var notificationsViewModel = NotificationsViewModel()

    public var body: some View {
        NavigationStack(path: $router.path) {
            HomeScreen()
                .HomeGraph()
                .LoginGraph()
               // .ListingGraph()
                .SettingsGraph()
        }
        .BottomSheetGraph()
        .notificationHost()
        .tint(Color.roomie.pine)
        .environment(router)
        .environment(roomiesViewModel)
        .environment(paymentsViewModel)
        .environment(notificationsViewModel)
        .environment(PermissionManager.shared)
        .environment(LocationRepository.shared)
        .environment(FilePickerRepository.shared)
        .environment(UserSessionManager.shared)
    }
}

#Preview {
    AppNavHost()
}
