//
//  SignInScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation

/// Pantalla de registro de usuario (Crear cuenta) en TrustedRoomie.
/// Equivalente en SwiftUI al composable `SignInScreen` de Jetpack Compose (`ui.screen.onboarding`).
@MainActor
public struct SignInScreen: View {
    @Environment(NavigationRouter.self) private var router
    @State private var onboardingViewModel = OnboardingViewModel()

    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var password: String = ""

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image("person_icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 56, height: 56)

                Text("auth.signin.title")
                    .roomieFont(.display)
                    .foregroundStyle(Color.roomie.ink)

                Text("auth.signin.subtitle")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)

                InputWithLabel(
                    label: "auth.signin.full_name",
                    placeHolder: "auth.signin.full_name_placeholder",
                    text: $fullName
                )

                InputWithLabel(
                    label: "auth.signin.email_label",
                    placeHolder: "auth.signin.email_placeholder",
                    text: $email
                )

                InputWithLabel(
                    label: "auth.signin.password_label",
                    placeHolder: "auth.signin.password_placeholder",
                    text: $password,
                    isSecure: true
                )

                FormErrorText(message: onboardingViewModel.errorMessage)

                GreenCTAButton(text: "auth.signin.cta") {
                    onboardingViewModel.signUp(email: email, password: password, name: fullName, router: router)
                }
                .frame(maxWidth: .infinity)
                .formSubmitState(
                    isEnabled: !fullName.isEmpty && !email.isEmpty && !password.isEmpty && !onboardingViewModel.isLoading,
                    isSubmitting: onboardingViewModel.isLoading
                )

                Text("auth.signin.terms_notice")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .scrollIndicators(.hidden)
    }
}

#Preview {
    NavigationStack {
        SignInScreen()
    }
    .environment(NavigationRouter())
}
