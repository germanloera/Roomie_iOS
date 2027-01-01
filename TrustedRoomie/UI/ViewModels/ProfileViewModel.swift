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
    public var history: [TenantResidenceHistory] = []
    public var reviews: [Review] = []
    /// Casa donde vive y su anuncio, o nil si no tiene.
    public var home: Property?
    public private(set) var homeListing: ListingWithProperty?

    /// Promedio de estrellas recibidas, o nil si aún no tiene reseñas.
    public var averageRating: Double? {
        reviews.isEmpty ? nil : Double(reviews.reduce(0) { $0 + $1.stars }) / Double(reviews.count)
    }

    public private(set) var isSaving = false
    public private(set) var isSavingHome = false
    public var homeErrorMessage: String?

    /// El titular puede vivir en la casa de otra persona; solo puede cambiar la suya.
    public var ownsHome: Bool {
        guard let home, canEdit else { return false }
        return home.titularUserId.lowercased() == user.id.orEmpty.lowercased()
    }

    public var isLoading = false
    /// Falló la última carga. Lo que ya se había leído se conserva.
    public private(set) var loadFailed = false
    public var errorMessage: String?

    /// Antes de cargar, `user` está vacío y guardarlo borraría los datos reales.
    public var canEdit: Bool { !user.id.orEmpty.isEmpty }
    
    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    private let sessionManager: UserSessionManager
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    /// Guardados del interruptor: una carga que empezó antes traería el valor anterior.
    @ObservationIgnored private var homeSaves = 0
    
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
                    await reload()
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
    
 
    

    
    deinit {
        sessionTaskHolder.cancel()
    }
    
    
}

/// Estension para la actualizacion de la informacion del usuario
extension ProfileViewModel{
    
    /// Guarda los datos personales del usuario y los contactos de emergencia en Supabase.
    public func save(onSuccess: (() -> Void)? = nil)  {
        Task { if await saveChanges() { onSuccess?() } }
    }

    /// Devuelve si se guardó.
    func saveChanges() async -> Bool {
        guard canEdit, !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            try await supabaseRepository.updateUserData(user)
            try await supabaseRepository.updateEmergencyContact([contact1, contact2])
        } catch {
            e("ProfileViewModel -> Save ", error: error)
            errorMessage = L10n.string("payments.error.generic")
            return false
        }
        await refreshUser()
        return true
    }
    
    /// Guarda si el titular vive en su propiedad. Si falla, el interruptor vuelve a su valor anterior.
    public func setLivesInHome(_ lives: Bool) async {
        guard ownsHome, !isSavingHome, let previous = home, let id = previous.id else { return }
        isSavingHome = true
        defer {
            isSavingHome = false
            homeSaves += 1
        }
        home?.ownerLivesInProperty = lives
        do {
            home?.ownerLivesInProperty = try await supabaseRepository
                .setOwnerLivesInProperty(lives, propertyId: id).ownerLivesInProperty
        } catch {
            e("ProfileViewModel -> setLivesInHome ", error: error)
            home?.ownerLivesInProperty = previous.ownerLivesInProperty
            homeErrorMessage = L10n.string("payments.error.generic")
        }
    }

    /// Cierra la sesión activa a través de AuthRepository.
    public func signOut() async throws {
        try await authRepository.signOut()
    }
    
    
    
    
    
}

/// Extension para desplegar en informacion del usuario en la pantalla de perfil
extension ProfileViewModel{
    
    /// Igual que `refreshUser()`, salvo que ya haya una carga en curso.
    public func reload() async {
        guard !isLoading else { return }
        await refreshUser()
    }

    /// Refresca los datos del usuario actual y sus contactos de emergencia desde Supabase.
    public func refreshUser() async {
        isLoading = true
        let homeSaves = homeSaves
        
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
                contact1 = contacts.first ?? contact1
                contact2 = contacts.last ?? contact2
                self.history = history
                self.reviews = reviews
                if homeSaves == self.homeSaves, !isSavingHome {
                    self.home = home
                    self.homeListing = homeListing
                }
            }
            loadFailed = false
            isLoading = false
        } catch {
            e("ProfileViewModel -> refreshUser ", error: error)
            errorMessage = L10n.string("common.load_error")
            loadFailed = true
            isLoading = false
            
        }
    }
    
    
    
    
    
}
