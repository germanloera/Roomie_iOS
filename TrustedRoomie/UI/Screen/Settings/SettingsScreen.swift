//
//  SettingsScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla principal de ajustes del usuario con accesos a datos personales, notificaciones, privacidad, modo oscuro y cierre de sesión.
/// Equivalente en SwiftUI al composable `SettingsScreen` de Jetpack Compose (`ui.screen.settings`).
@MainActor
public struct SettingsScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @State private var onboarding : OnboardingViewModel = OnboardingViewModel()

    @State private var bottomSheetVisibility: Bool = false
    
    private var title = ""
    public init(title: String) {
        self.title = title
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16){
            
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 13) {
                    SettingOptionItem(
                        title: "settings.account.personal_info",
                        subtitle: "settings.personal_info.subtitle",
                        iconName: "ic_profile",
                        iconBackground: .clear
                    ) {
                        router.navigate(to: SettingsRoute.PersonalInfoScreen())
                    }
                    
                    SettingOptionItem(
                        title: "settings.preferences.notifications",
                        subtitle: "settings.notifications.subtitle",
                        iconName: "settings_notification",
                        iconBackground: .clear
                    ) {
                        router.navigate(to: SettingsRoute.NotificationsScreen())
                    }
                    
                    SettingOptionItem(
                        title: "settings.account.privacy",
                        iconName: "shield_check",
                        iconBackground: .clear
                    ) {
                        router.navigate(to: SettingsRoute.PrivacyScreen())
                    }
                    
                    
                    
                  
                        VStack(alignment: .leading, spacing: 0) {
                            SettingOptionItemContent(
                                title: "settings.logout",
                                icon: Image("exit_icon"),
                                titleColor: Color.roomie.destructive,
                                iconBackground: .clear,
                                iconTint: Color.roomie.destructive,
                                rightIcon: nil
                            ) {
                                
                                    router.presentBottomSheet(.logout(
                                        userEmail: sessionManager?.email ?? "",
                                        onLogout: {
                                            onboarding.logOut(router: router)
                    
                                        }
                                    ))
                              
                            }
                            .padding(6)

                            SettingOptionItemContent(
                                title: "settings.delete_account",
                                icon: Image("trash_icon"),
                                titleColor: Color.roomie.destructive,
                                iconBackground: .clear,
                                iconTint: Color.roomie.destructive,
                                rightIcon: nil
                            ) {
                                // Uno por apertura: así no queda el error de un intento anterior.
                                let vm = OnboardingViewModel()
                                router.presentBottomSheet(.custom(
                                    showDragHandle: false,
                                    canDismiss: { !vm.isLoading },
                                    content: AnyView(DeleteAccountBottomSheetContent(vm: vm))
                                ))
                            }
                            .padding(6)
                        }
                        .frame(maxWidth: .infinity)
                        .background(Color.roomie.destructiveContainer)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(Color.roomie.destructive, lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.04), radius: 1, x: 0, y: 1)
                        
                        
                    
                    
                    
                }
                .padding(.vertical, 10)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .screenFrame()
        .bg()
        .toolbar {
            
            ToolbarItem(placement: .principal) {
                TopBarCenter(title: self.title)
            }
            
        }
        
    }
    
}

#Preview {
    NavigationStack {
        SettingsScreen(title: "")
    }
    .BottomSheetGraph()
    .environment(NavigationRouter())
}
