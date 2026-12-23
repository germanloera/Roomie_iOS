//
//  ListingViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/1/26.
//

import Foundation
import Observation
import SwiftUI
import Combine
import MapKit


@Observable
@MainActor
public final class ListingViewModel : ObservableObject{
    
    private let location: LocationRepository
    private let repository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    
    public var property = Property()
    public var listing = Listing()
    public var user = User()
    
    public var  services: [ListingSharedService] = []
    public var rules: [ListingRule] = []
    public var  places: [ListingNearbyPlace] = []
    public var  amenities: [ListingAmenity] = []
    
    public var isSaving: Bool = false
    public var errorMessage: String?

    /// Sigue en `true` hasta que el detalle desaparece, para que otro toque durante la transición no abra dos chats.
    public private(set) var isContacting = false
    public var contactError: String?
    @ObservationIgnored private let contactTaskHolder = TaskHolder()
    
    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        locationrepository : LocationRepository? = nil
    ) {
        self.repository = supabaseRepository
        self.authRepository = authRepository
        self.location = locationrepository ?? .shared
        self.getUser()
    }
    
    public func getUser() {
        Task{
            do {
                let user = try await repository.getCurrentUserData()
                self.user = user
            } catch {
                e( error)
                
                
            }
        }
    }
    
    public func getLocationAddress(){
        Task{
            do{
                try await  location.updateLocation()
                if let current = location.currentLocation{
                    self.property.latitude = current.latitude
                    self.property.longitude = current.latitude
                    let clLocation = CLLocation(latitude: current.latitude, longitude: current.longitude)
                    
                    
                    if let request = MKReverseGeocodingRequest(location:  clLocation){
                        let addr = try await request.mapItems
                        
                        guard let item = addr.first else { return }
                        /*  // Dirección ya formateada
                         print("Completa: \(item.address?.fullAddress ?? "-")")
                         print("Corta: \(item.address?.shortAddress ?? "-")")
                         
                         // Ciudad y región
                         let rep = item.addressRepresentations
                         print("Ciudad: \(rep?.cityName ?? "-")")
                         print("Ciudad con contexto: \(rep?.cityWithContext ?? "-")")
                         print("Región/país: \(rep?.regionName ?? "-")")
                         
                         // Componentes individuales (calle, número, estado, CP...)
                         let p = item.placemark   // MKPlacemark, hereda de CLPlacemark
                         print("Calle: \(p.thoroughfare ?? "-")")
                         print("Número: \(p.subThoroughfare ?? "-")")
                         print("Colonia: \(p.subLocality ?? "-")")
                         print("Ciudad: \(p.locality ?? "-")")
                         print("Estado: \(p.administrativeArea ?? "-")")
                         print("CP: \(p.postalCode ?? "-")")
                         print("País: \(p.country ?? "-")")*/
                        
                        let p = item.placemark
                        property.exactAddress = "\(p.thoroughfare ?? "") \(p.subThoroughfare ?? "" )"
                        property.zone = p.subLocality ?? ""
                        property.zip = p.postalCode ?? ""
                        property.city = p.locality ?? ""
                        property.state = p.administrativeArea ?? ""
                        
                        
                    }
                    
                    
                }
            }catch{
                e("getLocation Error")
                e(error)
            }
        }
        
        
    }
    
    func updateSharedServices(items: [ListingSharedService]){
        
        self.services = items
        i(items)
        
    }
    
    func getCoordinates() async throws -> CLLocationCoordinate2D {
        let addressComponents = [
            property.exactAddress,
            property.city,
            property.state
        ]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        guard !addressComponents.isEmpty else {
            throw LocationError.emptyAddress
        }
        
        let countryCode = property.countryCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let fullAddress = (countryCode.isEmpty ? addressComponents : addressComponents + [countryCode])
            .joined(separator: ", ")
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = fullAddress
        
        let response = try await MKLocalSearch(request: request).start()
        
        guard let coordinate = response.mapItems.first?.location.coordinate else {
            throw LocationError.geocodingFailed("No se encontraron coordenadas para la dirección proporcionada.")
        }
        
        return coordinate
    }
}

/// MARK: - Load Listing info
public extension ListingViewModel{
    
    /// MARK: - Load Listing info
    func getSharedServices(id: String) async {
        do {
            let services = try await repository.getSharedServices(id: id)
            self.services = services
        } catch {
            e(error)
        }
        
    }
    
    func getAmenities(id: String) async {
        
        do {
            let amenities = try await repository.getAmenities(id: id)
            self.amenities = amenities
        } catch {
            e(error)
        }
        
    }
    
    func getNearbyPlaces(id: String) async {
        
        do {
            let places = try await repository.getNearbyPlaces(id: id)
            self.places = places
        } catch {
            e(error)
        }
    }
    
    func getRules(id: String)  async {
        
        do {
            let rules = try await repository.getRules(id: id)
            self.rules = rules
        } catch {
            e(error)
        }
        
    }
    
    func loadListingInfo(id: String){
        Task{
            await getSharedServices(id: id)
            await getAmenities(id: id)
            await getNearbyPlaces(id: id)
            await getRules(id: id)
            i("")
        }
    }
    
}

// MARK: - Contactar al titular
public extension ListingViewModel{

    /// Abre el chat del anuncio con su titular; el servidor lo crea si no existe.
    func contact(listingId: String, router: NavigationRouter?) {
        guard !isContacting, !listingId.isEmpty else { return }
        isContacting = true
        contactError = nil

        contactTaskHolder.task = Task {
            do {
                let chatId = try await repository.startListingChat(listingId: listingId)
                guard !Task.isCancelled else { return }
                router?.navigate(to: HomeRoute.Messages(chatId: chatId))
            } catch {
                guard !Task.isCancelled else { return }
                e("ListingViewModel -> contact", error: error)
                contactError = (error as? ChatError)?.errorDescription ?? L10n.string("chats.error.contact")
                isContacting = false
            }
        }
    }

    /// Al salir del detalle: si aún no hay respuesta, ya no se abre el chat.
    func endContact() {
        contactTaskHolder.cancel()
        isContacting = false
    }
}

/// MARK: - Save Listing Info
public extension ListingViewModel{
    
    
    func saveChanges(router: NavigationRouter?) {
        guard !isSaving else { return }
        
        isSaving = true
        errorMessage = nil
        
        Task {
            defer { isSaving = false }
            
            do {
                self.property.countryCode = "MX"
                let coordinate = try await getCoordinates()
                self.property.latitude = coordinate.latitude
                self.property.longitude = coordinate.longitude
                
                if let userid = self.user.id {
                    self.property.titularUserId = userid
                    self.listing.titularUserId = userid
                }
                i("Saving Property")
                self.property = try await self.repository.saveProperty(property: self.property, saveLocally: false)
                i("SAved Property")
                if let propertyId = self.property.id {
                    self.listing.propertyId = propertyId
                    self.listing.currency = "MXN"
                }
                
                i("Saving listing")
                self.listing = try await self.repository.saveListing(listing: self.listing, saveLocally: false)
                
                
                
                i("SAved listing")
                
                await saveAmenities()
                await saveRules()
                await savePlaces()
                await saveServices()
                
                // La ocupación va primero para que exista cuando aparezcan las tabs de titular.
                await saveTitularOccupant()
                await saveLeaseholderRole()
                
                router?.back()
            } catch {
                self.errorMessage = error.localizedDescription
                e(error)
            }
        }
    }
    
    private func saveAmenities() async  {
        if !self.amenities.isEmpty {
            do{
                self.amenities = self.amenities.map { amenity in
                    amenity.copy(listingId: self.listing.id)
                }
                
                try await self.repository.saveAmenities(amenities: self.amenities)
                
            }catch{
                e("saveAmenities Error")
                e(error)
            }
        }
    }
    
    private func saveRules() async {
        if !self.rules.isEmpty {
            do{
                
                self.rules = self.rules.map { r in
                    r.copy(listingId: self.listing.id)
                }
                
                try await self.repository.saveListingRules(rules: self.rules)
            }catch{
                e("saveRules Error")
                e(error)
            }
            
        }
    }
    
    private func savePlaces() async {
        if !self.places.isEmpty {
            do{
                self.places = self.places.map { p in
                    p.copy(listingId: self.listing.id)
                }
                try await self.repository.saveNearbyPlaces(places: self.places)
            }catch{
                e("savePlaces Error")
                e(error)
            }
            
        }
    }
    
    private func saveServices() async {
        if !self.services.isEmpty {
            do{
                self.services = self.services.map { s in
                    s.copy(listingId: self.listing.id)
                }
                try await self.repository.saveSharedServices(services: self.services)
            }catch{
                e("saveServices Error")
                e(error)
            }
        }
        
    }
    
    private func saveTitularOccupant() async {
        guard let propertyId = self.property.id, let userId = self.user.id else {
            e("saveTitularOccupant Error: falta el id de la propiedad o del usuario")
            return
        }
        do{
            try await self.repository.addTitularOccupant(propertyId: propertyId, userId: userId)
        }catch{
            e("saveTitularOccupant Error")
            e(error)
        }
    }
    
    /// Al publicar, el usuario pasa a `LEASEHOLDER`; si ya lo era, se queda como está.
    private func saveLeaseholderRole() async {
        guard self.user.role != .leaseholder else { return }
        guard let userId = self.user.id else {
            e("saveLeaseholderRole Error: falta el id del usuario")
            return
        }
        do{
            try await self.repository.markUserAsLeaseholder(userId: userId)
            self.user = try await self.authRepository.refreshSessionUser()
            // RLS puede ignorar el UPDATE sin lanzar error, por eso se revisa el rol guardado.
            if self.user.role != .leaseholder {
                e("saveLeaseholderRole Error: el rol sigue siendo \(self.user.role.rawValue)")
            }
        }catch{
            e("saveLeaseholderRole Error")
            e(error)
        }
    }
    
    
    
    
    
}
