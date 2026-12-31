//
//  PrivacyScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla de privacidad, seguridad y verificación del usuario.
/// Equivalente en SwiftUI al composable `PrivacyScreen` de Jetpack Compose (`ui.screen.settings`).
@MainActor
public struct PrivacyScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?

    public var onBackTap: (() -> Void)?
    public var onChangePasswordTap: (() -> Void)?
    public var onPersonalInfoTap: (() -> Void)?

    public init(
        onBackTap: (() -> Void)? = nil,
        onChangePasswordTap: (() -> Void)? = nil,
        onPersonalInfoTap: (() -> Void)? = nil
    ) {
        self.onBackTap = onBackTap
        self.onChangePasswordTap = onChangePasswordTap
        self.onPersonalInfoTap = onPersonalInfoTap
    }

    public var body: some View {
      VStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 13) {
                    Text(L10n.string("settings.privacy.security").uppercased())
                        .roomieFont(.section)
                        .foregroundStyle(Color.roomie.mute)
                        .padding(.top, 4)

                    SettingOptionItem(
                        title: "settings.account.change_password",
                        subtitle: "settings.change_password.subtitle",
                        iconName: "lock_white",
                        iconBackground: Color.roomie.pineContainer
                    ) {
                        if let onChangePasswordTap {
                            onChangePasswordTap()
                        } else {
                            router?.navigate(to: SettingsRoute.ChangePasswordScreen())
                        }
                    }

                    if sessionManager?.currentUser?.verified == true {
                        Text(L10n.string("settings.privacy.verification").uppercased())
                            .roomieFont(.section)
                            .foregroundStyle(Color.roomie.mute)
                            .padding(.top, 8)

                        SettingOptionItem(
                            title: "settings.privacy.identity_verified",
                            subtitle: "settings.privacy.identity_verified.subtitle",
                            iconName: "shield_check",
                            rightIcon: nil
                        ) {
                            if let onPersonalInfoTap {
                                onPersonalInfoTap()
                            } else {
                                router?.navigate(to: SettingsRoute.PersonalInfoScreen())
                            }
                        }
                    }

                    Text(L10n.string("settings.privacy.danger_zone").uppercased())
                        .roomieFont(.section)
                        .foregroundStyle(Color.roomie.destructive)
                        .padding(.top, 8)

                    SettingOptionItem(
                        title: "settings.delete_account",
                        iconName: "trash_icon",
                        titleColor: Color.roomie.destructive,
                        iconBackground: .clear,
                        iconTint: Color.roomie.destructive,
                        rightIcon: nil
                    ) {
                        // Uno por apertura: así no queda el error de un intento anterior.
                        let vm = OnboardingViewModel()
                        router?.presentBottomSheet(.custom(
                            showDragHandle: false,
                            canDismiss: { !vm.isLoading },
                            content: AnyView(DeleteAccountBottomSheetContent(vm: vm))
                        ))
                    }
                }
                .padding(.vertical, 10)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
    }
}

#Preview {
    NavigationStack {
        PrivacyScreen()
    }
    .environment(NavigationRouter())
}
