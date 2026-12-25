//
//  ProfileScreenContent.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Estado de perfil para un usuario con sesión iniciada, con encabezado, tarjeta de usuario, dirección, publicaciones, contacto, historial y reseñas.
/// Equivalente en SwiftUI al composable `ProfileSessionStartedState` de Jetpack Compose (`ui.screen.home.tabs`).
public struct ProfileSessionStartedState: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var vm = StartupViewModel()
    @State private var profileVM = ProfileViewModel()
 

    
    public var body: some View {
        VStack(spacing: 0) {
           // ProfileHeader(onSettingsTap: onSettingsTap
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    UserCard(user: vm.user)
                    
                    if vm.userRole == .tenant || vm.userRole == .leaseholder{
                        ProfileCurrentAddress()
                    }
                    
                    
                    if vm.userRole == .leaseholder{
                        ProfileIsLeaseHolderInAddress()
                    }
                    
                    if vm.userRole == .registered || vm.userRole == .leaseholder{
                        ProfilePublishPlaceItem(showsMyListings: vm.userRole == .leaseholder)
                    }
                    
                    ProfileContactSection()
                    
                    ProfileHistory(history: profileVM.history)
                    
                    ProfileReviewsSection(reviews: profileVM.reviews)
                }
                .padding(.bottom, 20)
              
                
            }
            .scrollIndicators(.hidden)

        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        ProfileSessionStartedState()
            .padding(.horizontal, 20)
    }
}
