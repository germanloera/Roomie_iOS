//
//  ProfileViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import Foundation
import Observation
import SwiftUI
import Combine

/// Estado de UI para la pantalla de perfil.
/// Equivalente en Swift a `ProfileUIState` (`ui.vm`).
/*public struct ProfileUIState: Equatable, Sendable {
    public var initials: String
    public var user: User
    public var emergencyContact: [EmergencyContact]
    public var isLoading: Bool
    public var errorMessage: String?

    public init(
        initials: String = "",
        user: User = User(id: "", email: "", name: ""),
        emergencyContact: [EmergencyContact] = [],
        isLoading: Bool = false,
        errorMessage: String? = nil
    ) {
        self.initials = initials
        self.user = user
        self.emergencyContact = emergencyContact
        self.isLoading = isLoading
        self.errorMessage = errorMessage
    }
}*/

/// ViewModel para la gestión del perfil de usuario, información de contacto de emergencia
/// y persistencia con SupabaseRepository y AuthRepository.
/// Equivalente en SwiftUI a `ProfileViewModel` de Jetpack Compose (`ui.vm`).
@Observable
@MainActor
public final class ProfileViewModel {
  
   public var user: User = User(id: "", email: "", name: "")
    public var contact1 = EmergencyContact()
    public var contact2 = EmergencyContact()
    public var emergencyContact: [EmergencyContact] = []

    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()

    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.supabaseRepository = supabaseRepository
        self.authRepository = authRepository

        startObservingSession()
    }

    public convenience init(
        repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        auth: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.init(supabaseRepository: repository, authRepository: auth)
    }

    private func startObservingSession() {
        sessionTaskHolder.cancel()
        sessionTaskHolder.task = Task { [weak self] in
            guard let self else { return }
            for await session in self.authRepository.session {
                if Task.isCancelled { break }
                if case .authenticated(_, _, _) = session {
                   await refreshUser()
                    
                    //self.setUserDisplayName(userData)
                    
                }
            }
        }
    }

    /// Actualiza los datos del usuario y recalcula las iniciales.
    public func setUserDisplayName(_ user: User) {
        self.user = user
    }

    public func setName(_ name: String) {
        user.name = name
    }

    public func setNickname(_ nickname: String) {
        user.nickname = nickname
    }

    public func setPhone(_ phone: String) {
        user.phone = phone
    }

    public func setEmail(_ email: String) {
        user.email = email
    }

    /// Refresca los datos del usuario actual y sus contactos de emergencia desde Supabase.
    public func refreshUser() async {
       // uiState.isLoading = true
        //uiState.errorMessage = nil
        //defer { uiState.isLoading = false }

        do {
            let updatedData = try await supabaseRepository.getCurrentUserData()
            let contacts = try await supabaseRepository.getEmergencyContacts(userId: updatedData.id)
            self.user = updatedData
            self.emergencyContact = contacts
            contact1 = contacts.first ?? contact1
            contact2 = contacts.last ?? contact2
            
            
            
            //uiState.initials = updatedData.name.initials()
            //uiState.emergencyContact = contacts
        } catch {
            e("ProfileViewModel -> refreshUser ", error: error)
        
        }
    }

    /// Guarda los datos personales del usuario y los contactos de emergencia en Supabase.
    public func save(onSuccess: (() -> Void)? = nil)  {
      // uiState.isLoading = true
      //  uiState.errorMessage = nil
       // defer { uiState.isLoading = false }

        
        Task{
            
            do {
                try await supabaseRepository.updateUserData(user)
                try await supabaseRepository.updateEmergencyContact(emergencyContact)
                await refreshUser()
                onSuccess?()
            } catch {
                e("ProfileViewModel -> Save ", error: error)
            }
            
        }
        
        
        
        
        
    }

    /// Actualiza ambos contactos de emergencia asociándolos al `id` del usuario en sesión.
    public func updateEmergencyContacts(contact1: EmergencyContact, contact2: EmergencyContact) {
        
        self.emergencyContact[0] = contact1
        self.emergencyContact[1] = contact2
    
    }

    /// Cierra la sesión activa a través de AuthRepository.
    public func signOut() async throws {
        try await authRepository.signOut()
    }

    deinit {
        sessionTaskHolder.cancel()
    }
}
