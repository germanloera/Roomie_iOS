//
//  SupabaseRepository+Listing.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation
import Supabase

public extension SupabaseRepository {
    /// Consulta la tabla `listings` y decodifica a una lista de modelos `Listing`,
    /// o retorna los guardados en persistencia local según `policy`.
    func getAvailableListing(policy: PersistencePolicy) async throws -> [Listing] {
        let provider = self.provider
        return try await persistence.resolve(forKey: PersistenceKeys.availableListings, policy: policy) {
            let client = await provider.awaitClient()
            let listings: [Listing] = try await client
                .from("listings")
                .select()
                .execute()
                .value
            return listings
        }
    }

    func saveProperty(property: Property, saveLocally: Bool) async throws -> Property {
        let client = await provider.awaitClient()
        let result: Property = try await client.from("properties")
            .insert(property)
            .select()
            .single()
            .execute()
            .value

        if saveLocally, let id = result.id {
            try await persistence.save(result, forKey: PersistenceKeys.property(id: id))
        }

        return result
    }

    func saveListing(listing: Listing, saveLocally: Bool) async throws -> Listing {
        let client = await provider.awaitClient()
        let result: Listing = try await client.from("listings")
            .insert(listing)
            .select()
            .single()
            .execute()
            .value

        if saveLocally, let id = result.id {
            try await persistence.save(result, forKey: PersistenceKeys.listing(id: id))
        }

        return result
    }

    func saveSharedServices(services: [ListingSharedService]) async throws {
        let client = await provider.awaitClient()
        try await client.from("listing_shared_services").upsert(services).execute()
    }

    func saveListingRules(rules: [ListingRule]) async throws {
        let client = await provider.awaitClient()
        try await client.from("listing_rules").upsert(rules).execute()
    }

    func saveNearbyPlaces(places: [ListingNearbyPlace]) async throws {
        let client = await provider.awaitClient()
        try await client.from("listing_nearby_places").upsert(places).execute()
    }

    func saveAmenities(amenities: [ListingAmenity]) async throws {
        let client = await provider.awaitClient()
        try await client.from("listing_amenities").upsert(amenities).execute()
    }
}
