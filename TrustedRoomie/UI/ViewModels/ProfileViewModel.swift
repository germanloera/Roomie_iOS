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
    public var history: [TenantResidenceHistory] = []
    public var reviews: [Review] = []
    /// Casa donde vive y su anuncio, o nil si no tiene.
    public private(set) var home: Property?
    public private(set) var homeListing: ListingWithProperty?

    /// Promedio de estrellas recibidas, o nil si aún no tiene reseñas.
    public var averageRating: Double? {
        reviews.isEmpty ? nil : Double(reviews.reduce(0) { $0 + $1.stars }) / Double(reviews.count)
    }

    public var isLoading = false
    
    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    private let sessionManager: UserSessionManager
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    
    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        sessionManager: UserSessionManager = .shared
    ) {
        self.supabaseRepository = supabaseRepository
        self.authRepository = authRepository
        self.sessionManager = sessionManager
        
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
    
 
    

    
    deinit {
        sessionTaskHolder.cancel()
    }
    
    
}

/// Estension para la actualizacion de la informacion del usuario
extension ProfileViewModel{
    
    /// Guarda los datos personales del usuario y los contactos de emergencia en Supabase.
    public func save(onSuccess: (() -> Void)? = nil)  {
        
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
    
    
    
    
    
}

/// Extension para desplegar en informacion del usuario en la pantalla de perfil
extension ProfileViewModel{
    
    /// Refresca los datos del usuario actual y sus contactos de emergencia desde Supabase.
    public func refreshUser() async {
        isLoading = true
        
        do {
            let updatedData = try await supabaseRepository.getCurrentUserData()
            
            if let userId = updatedData.id {
                let contacts = try await supabaseRepository.getEmergencyContacts(userId: userId)
                let history = try await supabaseRepository.getUserHistory(userId: userId)
                let reviews = try await supabaseRepository.getUserReviews(userId: userId, policy: .remoteOnly(saveLocally: false))
                let occupancy = try await supabaseRepository.getUserOccupancy(userId: userId)
                var home: Property?
                var homeListing: ListingWithProperty?
                if let occupancy {
                    home = try await supabaseRepository.getPropertyRow(id: occupancy.propertyId)
                    if let listingId = try await supabaseRepository.getPropertyListingId(propertyId: occupancy.propertyId) {
                        homeListing = try await supabaseRepository.getListing(id: listingId)
                    }
                }
                
                
                self.user = updatedData
                sessionManager.updateLocalUser(updatedData)
                self.emergencyContact = contacts
                contact1 = contacts.first ?? contact1
                contact2 = contacts.last ?? contact2
                self.history = history
                self.reviews = reviews
                self.home = home
                self.homeListing = homeListing
                
            }
            isLoading = false
        } catch {
            e("ProfileViewModel -> refreshUser ", error: error)
            isLoading = false
            
        }
    }
    
    
    
    
    
}
