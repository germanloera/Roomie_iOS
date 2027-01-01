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
    @AppStorage(ColorMode.storageKey) private var colorMode = ColorMode.system
    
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

                    BaseCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("settings.color_mode")
                                .roomieFont(.bodyStrong)
                                .foregroundStyle(Color.roomie.ink)

                            Picker("settings.color_mode", selection: $colorMode) {
                                ForEach(ColorMode.allCases, id: \.self) { Text($0.label) }
                            }
                            .pickerStyle(.segmented)
                        }
                    }

                    SettingOptionItem(
                        title: "settings.logout",
                        iconName: "exit_icon",
                        titleColor: Color.roomie.destructive,
                        iconBackground: .clear,
                        iconTint: Color.roomie.destructive,
                        rightIcon: nil
                    ) {
                        router.presentBottomSheet(.logout(
                            userEmail: sessionManager?.email ?? "",
                            onLogout: { onboarding.logOut(router: router) }
                        ))
                    }
                    .formSubmitState(isEnabled: !onboarding.isLoading, isSubmitting: onboarding.isLoading)
                }
                .padding(.vertical, 10)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .screenFrame()
        .bg()
        .errorAlert($onboarding.errorMessage)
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
