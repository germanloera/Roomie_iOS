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
                    UserCard(user: vm.user, averageRating: profileVM.averageRating)
                    
                    if let home = profileVM.home {
                        ProfileCurrentAddress(home: home, listing: profileVM.homeListing)
                    }
                    
                    
                    if vm.userRole == .leaseholder, profileVM.ownsHome, let home = profileVM.home {
                        ProfileIsLeaseHolderInAddress(
                            isLivingHere: home.ownerLivesInProperty,
                            isSaving: profileVM.isSavingHome,
                            onChange: { lives in Task { await profileVM.setLivesInHome(lives) } }
                        )
                    }
                    
                    if vm.userRole == .registered || vm.userRole == .leaseholder{
                        ProfilePublishPlaceItem(showsMyListings: vm.userRole == .leaseholder)
                    }
                    
                    ProfileContactSection()
                    
                    ProfileHistory(history: profileVM.history)
                    
                    ProfileResidenceReviews()

                    ProfileReviewsSection(reviews: profileVM.reviews, userName: vm.user.displayName)
                }
                .padding(.bottom, 20)
              
                
            }
            .scrollIndicators(.hidden)

        }
        .errorAlert($profileVM.homeErrorMessage)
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
