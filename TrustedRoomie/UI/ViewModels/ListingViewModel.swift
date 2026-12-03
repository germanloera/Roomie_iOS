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


@Observable
@MainActor
public final class ListingViewModel {
    
    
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
        Task{
            do{
                if let userid = self.user.id {
                    property.titularUserId = userid
                    listing.titularUserId = userid
                }
                
                self.property.countryCode = "MX"
 //               self.property = try  await repository.saveProperty(property: self.property,saveLocally: false)
                
                if let propertyId = property.id {
                    listing.propertyId = propertyId
                    listing.currency = "MXN"
                }
                
 //               self.listing = try await repository.saveListing(listing: self.listing, saveLocally: false)
                i("Property Saved")
 //               router?.back()
                
            }catch{
                e(error)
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
    
    func updateRules(items: [String]){
        
        
       // self.rules = items
        i(items)
        
    }
    
}
