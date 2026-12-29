//
//  PasswordRecoveryConfirmationScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation

/// Pantalla de confirmación de recuperación de contraseña.
/// Equivalente en SwiftUI al composable `PasswordRecoveryConfirmationScreen` de Jetpack Compose (`ui.screen.onboarding`).
public struct PasswordRecoveryConfirmationScreen: View {
    @Environment(NavigationRouter.self) private var router
    @State private var vm = OnboardingViewModel()
    @State private var code = ""
    @State private var newPassword = ""
    @State private var confirmation = ""
    
    public var email: String

    public init(email: String) {
        self.email = email
    }

    private var message: AttributedString {
        L10n.Auth.recoveryConfirmation(email)
            .highlight(words: [email], color: Color.roomie.ink)
    }
    
    public var body: some View {
    
        ScrollView {
            VStack(alignment: .center, spacing: 16) {
                Image("mail_icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 56, height: 56)
                
                Text("auth.recovery_confirm.title")
                    .font(.fraunces(.regular, size: 32))
                    .lineSpacing(40 - 32)
                    .foregroundStyle(Color.roomie.ink)
                
                BasicText(message)
                    .font(.dmSans(.semiBold, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                    .frame(maxWidth: .infinity, alignment: .center)
                
                InputWithLabel(
                    label: "auth.recovery_confirm.code_label",
                    placeHolder: "",
                    text: $code,
                    // Solo dígitos: Supabase envía códigos de 6 a 10.
                    format: .phone(mask: "##########")
                )
                .textContentType(.oneTimeCode)

                NewPasswordFields(newPassword: $newPassword, confirmation: $confirmation)

                FormErrorText(message: vm.errorMessage)

                GreenCTAButton(text: "settings.change_password.submit") {
                    vm.resetPassword(email: email, code: code, newPassword: newPassword, router: router)
                }
                .frame(maxWidth: .infinity)
                .formSubmitState(
                    isEnabled: !code.isEmpty && NewPasswordFields.isValid(newPassword, confirmation: confirmation) && !vm.isLoading,
                    isSubmitting: vm.isLoading
                )
            }
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }
}


#Preview {
    NavigationStack {
        PasswordRecoveryConfirmationScreen(email: "diego@correo.com")
    }
    .environment(NavigationRouter())
}
