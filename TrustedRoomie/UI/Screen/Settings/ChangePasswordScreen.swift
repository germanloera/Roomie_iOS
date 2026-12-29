//
//  ChangePasswordScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla de cambio de contraseña dentro de los ajustes del usuario.
/// Equivalente en SwiftUI al composable `ChangePasswordScreen` de Jetpack Compose (`ui.screen.settings`).
@MainActor
public struct ChangePasswordScreen: View {
    @Environment(NavigationRouter.self) private var router
    @State private var vm = OnboardingViewModel()

    @State private var currentPassword: String = ""
    @State private var newPassword: String = ""
    @State private var confirmNewPassword: String = ""

    public var body: some View {
        VStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 13) {
                    Text(
                        "settings.change_password.instructions"
                    )
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    InputWithLabel(
                        label: "settings.change_password.current_pwd",
                        placeHolder: "",
                        text: $currentPassword,
                        isSecure: true
                    )

                    NewPasswordFields(newPassword: $newPassword, confirmation: $confirmNewPassword)

                    FormErrorText(message: vm.errorMessage)

                    GreenCTAButton(text: "settings.change_password.submit") {
                        vm.changePassword(current: currentPassword, new: newPassword, router: router)
                    }
                    .formSubmitState(
                        isEnabled: !currentPassword.isEmpty
                            && NewPasswordFields.isValid(newPassword, confirmation: confirmNewPassword) && !vm.isLoading,
                        isSubmitting: vm.isLoading
                    )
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
        ChangePasswordScreen()
    }
    .environment(NavigationRouter())
}
