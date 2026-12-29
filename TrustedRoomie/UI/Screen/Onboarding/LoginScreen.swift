//
//  LoginScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation


public struct LoginScreen: View {
    @Environment(NavigationRouter.self) private var router 
    @State private var onboardingViewModel = OnboardingViewModel()
    
    @State private var email: String = ""
    @State private var password: String = ""
    
    public var body: some View {
        
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image("home_icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 56, height: 56)

                Text("auth.login.title")
                    .font(.fraunces(.regular, size: 32))
                    .lineSpacing(40 - 32)
                    .foregroundStyle(Color.roomie.ink)

                Text("auth.login.subtitle")
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)

                InputWithLabel(
                    label: "auth.login.email_label",
                    placeHolder: "auth.login.email_placeholder",
                    text: $email,
                    onTextChanged: { text in email = text }
                )

                InputWithLabel(
                    label: "auth.login.password_label",
                    placeHolder: "",
                    text: $password,
                    isSecure: true,
                    onTextChanged: { text in password = text }
                )

                Button("auth.login.forgot_password") {
                    router.navigate(to: OnboardingRoute.PasswordRecovery)
                }
                .font(.dmSans(.semiBold, size: 14))
                .foregroundStyle(Color.roomie.pine)

                FormErrorText(message: onboardingViewModel.errorMessage)

                GreenCTAButton(text: "auth.login.sign_in_button") {

                    onboardingViewModel.logIn(email: email, password: password, router: router)
                }
                .frame(maxWidth: .infinity)
                .formSubmitState(
                    isEnabled: !email.isEmpty && !password.isEmpty && !onboardingViewModel.isLoading,
                    isSubmitting: onboardingViewModel.isLoading
                )

                BeigeButton(text: "auth.signin.cta") {

                        router.navigate(to: OnboardingRoute.SignIn)

                }
                .frame(maxWidth: .infinity)
            }
        }
        .scrollIndicators(.hidden)
    }
} 


#Preview {
    NavigationStack {
        LoginScreen()
    }
    .environment(NavigationRouter())
}
