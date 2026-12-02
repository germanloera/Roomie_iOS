//
//  SupabaseRepository+Listing.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation
import Supabase

public extension SupabaseRepository {
    /// Consulta la tabla `listings` y decodifica a una lista de modelos `Listing`.
    func getAvailableListing() async throws -> [Listing] {
        
        let client = await provider.awaitClient()
        let listings: [Listing] = try await client
            .from("listings")
            .select()
            .execute()
            .value
        return listings
    }
    
    func saveProperty(property: Property) async throws -> Property{
        let client = await provider.awaitClient()
        let result : Property = try await  client.from("properties")
            .insert(property)
            .select()
            .single()
            .execute()
            .value
        
        return result
    }
    
    func saveListing(listing: Listing) async throws -> Listing{
        let client = await provider.awaitClient()
        let result : Listing = try await  client.from("listings")
            .insert(listing)
            .select()
            .single()
            .execute()
            .value
        
        return result
    }
    
    func saveSharedServices(services: [ListingSharedService]) async throws {
        let client = await provider.awaitClient()
    }
    func saveListingRules(rules: [ListingRule]) async throws {
        let client = await provider.awaitClient()
    }
    func saveNearbyPlaces(places: [ListingNearbyPlace]) async throws {
        let client = await provider.awaitClient()
    }
    
    func saveAmenities(amenities: [ListingAmenity]) async throws {
        let client = await provider.awaitClient()
    }
    
    
    
    
}
