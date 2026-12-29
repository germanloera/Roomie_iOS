//
//  OnboardingTests.swift
//  TrustedRoomieTests
//

import Foundation
import Supabase
import Testing
@testable import TrustedRoomie

@MainActor
struct OnboardingTests {
    private let auth = FakeAuthRepository()
    private let router = NavigationRouter()

    @Test func aFailedLoginShowsTheErrorAndStays() async {
        auth.result = .error(message: "Correo o contraseña incorrectos.")
        router.navigate(to: OnboardingRoute.Login)
        let vm = OnboardingViewModel(auth: auth)

        vm.logIn(email: " Ana@Correo.com ", password: "x", router: router)
        #expect(vm.isLoading)
        #expect(await eventually { vm.errorMessage == "Correo o contraseña incorrectos." })
        #expect(!vm.isLoading)
        #expect(auth.calls == ["signIn ana@correo.com"])
        #expect(router.isOnTop(OnboardingRoute.Login))
    }

    @Test func theRecoveryCodeScreenKeepsTheEmail() async {
        let vm = OnboardingViewModel(auth: auth)
        vm.sendRecoveryCode(email: "Ana@correo.com", router: router)
        #expect(await eventually { router.isOnTop(OnboardingRoute.PasswordRecoveryConfirmation(email: "ana@correo.com")) })

        vm.resetPassword(email: "ana@correo.com", code: " 123456 ", newPassword: "x", router: router)
        #expect(await eventually { router.path.isEmpty })
        #expect(auth.calls.last == "resetPassword ana@correo.com 123456")
    }

    @Test(arguments: [("Segura#2026", "Segura#2026", true), ("Segura#2026", "otra", false), ("segura#2026", "segura#2026", false), ("Aa#1", "Aa#1", false)])
    func newPasswordRules(password: String, confirmation: String, isValid: Bool) {
        #expect(NewPasswordFields.isValid(password, confirmation: confirmation) == isValid)
    }

    @Test func serverErrorsAreTranslated() throws {
        func message(_ code: ErrorCode, invalidCredentials: String = "auth.error.invalid_credentials") throws -> String {
            let response = try #require(HTTPURLResponse(url: URL(string: "https://x")!, statusCode: 400, httpVersion: nil, headerFields: nil))
            return AuthError.api(message: "raw", errorCode: code, underlyingData: Data(), underlyingResponse: response)
                .authMessage(invalidCredentials: invalidCredentials)
        }

        #expect(try message(.invalidCredentials) == L10n.string("auth.error.invalid_credentials"))
        #expect(try message(.invalidCredentials, invalidCredentials: "auth.error.wrong_current_password")
            == L10n.string("auth.error.wrong_current_password"))
        #expect(try message(.otpExpired) == L10n.string("auth.error.invalid_code"))
        #expect(URLError(.notConnectedToInternet).authMessage() == L10n.string("auth.error.generic"))
        #expect(L10n.string("auth.error.generic") != "auth.error.generic")
    }
}
