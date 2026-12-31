//
//  PasswordRecoveryScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation

/// Pantalla de recuperación de contraseña de TrustedRoomie.
/// Equivalente en SwiftUI al composable `PasswordRecoveryScreen` de Jetpack Compose (`ui.screen.onboarding`).
public struct PasswordRecoveryScreen: View {
    @Environment(NavigationRouter.self) private var router
    @State private var vm = OnboardingViewModel()

    @State private var email: String = ""

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image("lock_icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 56, height: 56)

                Text("auth.recovery.title")
                    .roomieFont(.display)
                    .foregroundStyle(Color.roomie.ink)

                Text("auth.recovery.subtitle")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)

                InputWithLabel(
                    label: "auth.login.email_label",
                    placeHolder: "auth.login.email_placeholder",
                    text: $email
                )

                FormErrorText(message: vm.errorMessage)

                GreenCTAButton(text: "auth.recovery.cta") {
                    vm.sendRecoveryCode(email: email, router: router)
                }
                .frame(maxWidth: .infinity)
                .formSubmitState(isEnabled: !email.isEmpty && !vm.isLoading, isSubmitting: vm.isLoading)
            }
        }
        .scrollIndicators(.hidden)
    }
}

#Preview {
    NavigationStack {
        PasswordRecoveryScreen()
    }
    .environment(NavigationRouter())
}
