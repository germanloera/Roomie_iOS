//
//  HomeScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation

/// Pantalla principal (MainScreen / HomeScreen) que orquesta la barra de navegación inferior adaptativa y las pestañas según `UserType`.
/// Equivalente en SwiftUI al composable `MainScreen` de Jetpack Compose (`ui.screen.home`).
@MainActor
public struct HomeScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @State private var startupViewmodel = StartupViewModel()




    public var body: some View {

        switch startupViewmodel.session {
        case .loading:
            // Si no se pudo conectar, la sesión nunca sale de `.loading`.
            if case .error = startupViewmodel.state {
                loadError
            } else {
                LoadingScreen().bg()
            }
        case .authenticated(_, _, let userData):
            // `userData` puede ser el usuario de reserva si falló la primera carga.
            HomeTabs(userType: sessionManager?.currentUser?.role ?? userData.role)
        case .guest, .anonymous:
            HomeTabs(userType: .new)
        case .error:
            loadError
        }
    }

    private var loadError: some View {
        VStack(spacing: 16) {
            Text("common.load_error")
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.ink)
                .multilineTextAlignment(.center)
            BaseSimpleButton(text: "common.retry") { startupViewmodel.retry() }
        }
        .frame(maxHeight: .infinity)
        .screenFrame()
        .bg()
    }
}
