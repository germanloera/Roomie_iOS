import Combine
import Orchard
import Foundation
import Observation
import SwiftUI

@Observable
@MainActor
public final class OnboardingViewModel {

    private let auth: any AuthRepository
    public private(set) var isLoading = false
    /// Último error, visible en el formulario hasta el siguiente intento.
    public private(set) var errorMessage: String?

    public init(auth: any AuthRepository = AuthRepositoryImpl.shared) {
        self.auth = auth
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

    public func logOut( router: NavigationRouter){
        Task{
            do{
                try await auth.signOut()
                router.popToRoot()
            }catch{
                e("Logout Error", error: error)
            }
            
        }
    }
    
    
    
    
    
    

}

private extension String {
    var normalizedEmail: String { lowercased().trimmingCharacters(in: .whitespacesAndNewlines) }
}
