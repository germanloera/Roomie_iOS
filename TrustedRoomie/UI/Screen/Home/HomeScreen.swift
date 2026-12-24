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

        switch startupViewmodel.session{
         
        case .loading:
          
                LoadingScreen().bg()
            
        case .authenticated(_,_, let userData):
            // `userData` puede ser el usuario de reserva si falló la primera carga.
            HomeTabs(userType: sessionManager?.currentUser?.role ?? userData.role)
        case .guest:
            HomeTabs(userType: .new)
        default:
            VStack(spacing: 16) {
             
                ProgressView()
                
                
                ProgressView("common.error")
                    .tint(.blue)
                    .controlSize(.large)
            }
       
        }
      
    }
}

