//
//  PrivacyScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla de privacidad y seguridad del usuario.
/// Equivalente en SwiftUI al composable `PrivacyScreen` de Jetpack Compose (`ui.screen.settings`).
@MainActor
public struct PrivacyScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var visibility = ContactVisibilityViewModel()

    public var onBackTap: (() -> Void)?
    public var onChangePasswordTap: (() -> Void)?

    public init(
        onBackTap: (() -> Void)? = nil,
        onChangePasswordTap: (() -> Void)? = nil
    ) {
        self.onBackTap = onBackTap
        self.onChangePasswordTap = onChangePasswordTap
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

                    Text(L10n.string("settings.privacy.contact_visibility").uppercased())
                        .roomieFont(.section)
                        .foregroundStyle(Color.roomie.mute)
                        .padding(.top, 8)

                    SwitchItem(
                        title: "settings.privacy.show_contact_numbers",
                        subtitle: "settings.privacy.show_contact_numbers.subtitle",
                        iconName: "ic_person_large",
                        isOn: Binding(get: { visibility.isVisible }, set: { visibility.setVisible($0) })
                    )
                    .disabled(!visibility.canEdit)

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
        .errorAlert($visibility.errorMessage)
        .task { await visibility.load() }
    }
}

#Preview {
    NavigationStack {
        PrivacyScreen()
    }
    .environment(NavigationRouter())
}
