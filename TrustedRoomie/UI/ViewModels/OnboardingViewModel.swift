import Combine
import Orchard
import Foundation
import Observation
import SwiftUI

@Observable
@MainActor
public final class OnboardingViewModel {

    private let auth: any AuthRepository
    private let repository: any SupabaseRepositoryProtocol
    private let photoFiles: any ListingPhotoRepository
    public private(set) var isLoading = false
    /// Último error, visible en el formulario hasta el siguiente intento.
    public var errorMessage: String?

    public init(
        auth: any AuthRepository = AuthRepositoryImpl.shared,
        repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        photoFiles: any ListingPhotoRepository = ListingPhotoRepositoryImpl()
    ) {
        self.auth = auth
        self.repository = repository
        self.photoFiles = photoFiles
    }

    public func signUp(email: String, password: String, name: String, router: NavigationRouter) {
        submit(onSuccess: router.popToRoot) { [auth] in
            await auth.signUp(email: email.normalizedEmail, password: password, name: name.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    public func logIn(email: String, password: String, router: NavigationRouter) {
        submit(onSuccess: router.popToRoot) { [auth] in
            await auth.signIn(email: email.normalizedEmail, password: password)
        }
    }

    public func changePassword(current: String, new: String, router: NavigationRouter) {
        submit(onSuccess: router.pop) { [auth] in
            await auth.changePassword(current: current, new: new)
        }
    }

    public func sendRecoveryCode(email: String, router: NavigationRouter) {
        let email = email.normalizedEmail
        submit(onSuccess: { router.navigate(to: OnboardingRoute.PasswordRecoveryConfirmation(email: email)) }) { [auth] in
            await auth.sendRecoveryCode(email: email)
        }
    }

    public func resetPassword(email: String, code: String, newPassword: String, router: NavigationRouter) {
        submit(onSuccess: router.popToRoot) { [auth] in
            await auth.resetPassword(
                email: email, code: code.trimmingCharacters(in: .whitespacesAndNewlines), newPassword: newPassword
            )
        }
    }

    public func deleteAccount(router: NavigationRouter) {
        submit(onSuccess: {
            router.dismissBottomSheet()
            router.popToRoot()
        }) { [auth, repository, photoFiles] in
            let userId: String
            let listingIds: [String]
            do {
                guard let id = await repository.currentUserId() else { throw URLError(.userAuthenticationRequired) }
                userId = id
                // Antes de eliminar: después ya no se sabe qué fotos borrar.
                listingIds = try await repository.getOwnListings(userId: id).compactMap(\.id)
                try await repository.deleteAccount()
            } catch {
                e("OnboardingViewModel -> deleteAccount", error: error)
                return .error(
                    message: (error as? DeleteAccountError)?.errorDescription ?? L10n.string("settings.delete_account.error")
                )
            }

            // La cuenta ya no existe: lo que falle desde aquí no se puede reintentar.
            for listingId in listingIds {
                do {
                    try await photoFiles.removeUnused(userId: userId, listingId: listingId, keepUrls: [])
                } catch {
                    e("OnboardingViewModel -> deleteAccount photos", error: error)
                }
            }
            do {
                try await auth.signOut()
            } catch {
                e("OnboardingViewModel -> deleteAccount signOut", error: error)
            }
            return .success
        }
    }

    private func submit(onSuccess: @escaping () -> Void, _ request: @escaping () async -> AuthResult) {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        Task {
            let result = await request()
            isLoading = false
            switch result {
            case .success: onSuccess()
            case .error(let message): errorMessage = message
            }
        }
    }

    public func logOut(router: NavigationRouter) {
        submit(onSuccess: router.popToRoot) { [auth] in
            do {
                try await auth.signOut()
                return .success
            } catch {
                e("OnboardingViewModel -> logOut", error: error)
                return .error(message: L10n.string("settings.logout.error"))
            }
        }
    }
}

private extension String {
    var normalizedEmail: String { lowercased().trimmingCharacters(in: .whitespacesAndNewlines) }
}
