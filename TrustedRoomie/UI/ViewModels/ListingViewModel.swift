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
    
    
    private let repository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    
    public var property = Property()
    public var listing = Listing()
    public var user = User()
    
    public var  services: [ListingSharedService] = []
    public var rules: [ListingRule] = []
    public var  places: [ListingNearbyPlace] = []
    public var  amenities: [ListingAmenity] = []
    
    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.repository = supabaseRepository
        self.authRepository = authRepository
        self.getUser()
    }
    
    func saveChanges(router: NavigationRouter?){
      
        getCoordinates{
            Task{
                do{
                    
                    
                    if let userid = self.user.id {
                        self.property.titularUserId = userid
                        self.listing.titularUserId = userid
                    }
                    
                    self.property.countryCode = "MX"
                    self.property = try  await self.repository.saveProperty(property: self.property,saveLocally: false)
                    
                    
                    if let propertyId = self.property.id {
                        self.listing.propertyId = propertyId
                        self.listing.currency = "MXN"
                    }
                    
                    self.listing = try await self.repository.saveListing(listing: self.listing, saveLocally: false)
                    
                    self.amenities = self.amenities.map{ amenity in
                        amenity.copy(listingId: self.listing.id)
                    }
                    
                    self.rules = self.rules.map{ r in
                        r.copy(listingId: self.listing.id)
                    }
                    self.places = self.places.map{ p in
                        p.copy(listingId: self.listing.id)
                    }
                    self.services = self.services.map{ s in
                        s.copy(listingId: self.listing.id)
                    }
                    
                    try await  self.repository.saveAmenities(amenities: self.amenities)
                    try await  self.repository.saveListingRules(rules: self.rules)
                    try await  self.repository.saveNearbyPlaces(places: self.places)
                    try await  self.repository.saveSharedServices(services: self.services)
                    
                    router?.back()
                    
                }catch{
                    e(error)
                }
            }
        }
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
    
    
    
    
    func updateSharedServices(items: [ListingSharedService]){
        
        self.services = items
        i(items)
        
    }
    
    func updateRules(){
        i(rules)
        
    }
    
    func getCoordinates(action: (() -> Void )? = nil){
        let textAddress = " \(property.exactAddress), \(property.city), \(property.state), \(property.countryCode)"
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = textAddress
        MKLocalSearch(request: request).start{ response, error  in
            
            if let item = response?.mapItems.first {
                let coord = item.location.coordinate
                self.property.latitude = coord.latitude
                self.property.longitude = coord.longitude
                if let a = action{
                    a()
                }
            }
        }
    }
    
}
