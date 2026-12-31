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

    @Test func aFailedLogoutShowsTheErrorAndStays() async {
        router.navigate(to: SettingsRoute.Settings())
        let vm = OnboardingViewModel(auth: auth)
        auth.signOutFails = true

        vm.logOut(router: router)
        #expect(await eventually { vm.errorMessage == L10n.string("settings.logout.error") })
        #expect(L10n.string("settings.logout.error") != "settings.logout.error")
        #expect(!router.path.isEmpty)

        auth.signOutFails = false
        vm.logOut(router: router)
        #expect(await eventually { router.path.isEmpty })
        #expect(vm.errorMessage == nil)
    }

    // MARK: - Eliminar la cuenta

    /// Con dos anuncios, la hoja abierta y Configuración a la vista.
    private func makeAccount() -> (vm: OnboardingViewModel, server: FakeSupabaseRepository, files: FakePhotoFiles) {
        let server = FakeSupabaseRepository()
        let files = FakePhotoFiles()
        server.ownListings = [ListingWithProperty(id: "a"), ListingWithProperty(id: "b")]
        router.navigate(to: OnboardingRoute.Login)
        router.presentBottomSheet(.logout(userEmail: ""))
        return (OnboardingViewModel(auth: auth, repository: server, photoFiles: files), server, files)
    }

    @Test func deletingTheAccountFollowsTheOrder() async {
        let (vm, server, files) = makeAccount()
        var steps: [String] = []
        server.onDeleteAccount = { steps += server.calls }
        files.onRemove = { steps.append("photos \($0)") }
        auth.onSignOut = { steps.append("signOut") }

        vm.deleteAccount(router: router)
        #expect(router.isBottomSheetPresented)
        #expect(await eventually { router.path.isEmpty })
        #expect(steps == ["own user-1", "deleteAccount", "photos user-1/a []", "photos user-1/b []", "signOut"])
        #expect(!router.isBottomSheetPresented)
        #expect(vm.errorMessage == nil)
    }

    @Test(arguments: [
        (DeleteAccountError.hasTenants as any Error, "settings.delete_account.has_tenants"),
        (URLError(.timedOut), "settings.delete_account.error")
    ])
    func aRejectedDeletionKeepsTheSession(error: any Error, key: String) async {
        let (vm, server, files) = makeAccount()
        var removed = 0
        files.onRemove = { _ in removed += 1 }
        server.deleteAccountError = error

        vm.deleteAccount(router: router)
        #expect(await eventually { vm.errorMessage == L10n.string(key) })
        #expect(L10n.string(key) != key)
        #expect(!vm.isLoading)
        #expect(removed == 0)
        #expect(auth.calls.isEmpty)
        #expect(router.isBottomSheetPresented)
        #expect(!router.path.isEmpty)
    }

    @Test func withoutTheListingsNothingIsDeleted() async {
        let (vm, server, _) = makeAccount()
        server.ownListings = nil

        vm.deleteAccount(router: router)
        #expect(await eventually { vm.errorMessage == L10n.string("settings.delete_account.error") })
        #expect(!server.calls.contains("deleteAccount"))
        #expect(auth.calls.isEmpty)
    }

    @Test func failuresAfterTheDeletionDoNotStopTheExit() async {
        let (vm, _, files) = makeAccount()
        var removed = 0
        files.onRemove = { _ in removed += 1 }
        files.failsToRemove = true
        auth.signOutFails = true

        vm.deleteAccount(router: router)
        #expect(await eventually { router.path.isEmpty })
        #expect(removed == 2)
        #expect(auth.calls == ["signOut"])
        #expect(!router.isBottomSheetPresented)
        #expect(vm.errorMessage == nil)
    }

    @Test func twoTapsDeleteOnce() async {
        let (vm, server, _) = makeAccount()
        vm.deleteAccount(router: router)
        vm.deleteAccount(router: router)
        #expect(await eventually { router.path.isEmpty })
        #expect(server.calls.count { $0 == "deleteAccount" } == 1)
        #expect(auth.calls == ["signOut"])
    }

    @Test func signingInFromProfileStaysInProfile() {
        #expect(HomeTabs.initialTab(for: .registered, fromProfile: true) == HomeTabsRegistered.profile.id)
        #expect(HomeTabs.initialTab(for: .tenant, fromProfile: true) == HomeTabsTenantLeaseholder.profile.id)
        #expect(HomeTabs.initialTab(for: .leaseholder, fromProfile: true) == HomeTabsTenantLeaseholder.profile.id)
        #expect(HomeTabs.initialTab(for: .new, fromProfile: true) == 0)
        #expect(HomeTabs.initialTab(for: .registered, fromProfile: false) == 0)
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
