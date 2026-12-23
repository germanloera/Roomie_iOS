//
//  SupabaseRepository+Explore.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/4/26.
//
import Supabase
import Foundation

public extension SupabaseRepository {

    /// Anuncios disponibles que cumplen la búsqueda. Sin coordenadas no se pueden ubicar en el mapa.
    func getNearbyProperties(_ search: ListingSearch) async throws -> [ListingWithProperty] {
        let client = await provider.awaitClient()
        var query = client
            .from("listings_with_properties")
            .select()
            .eq("status", value: ListingStatusEnum.disponible.rawValue)
            .not("latitude", operator: .is, value: "null")
            .not("longitude", operator: .is, value: "null")

        if let bounds = search.bounds {
            query = query
                .gte("latitude", value: bounds.south)
                .lte("latitude", value: bounds.north)
                .gte("longitude", value: bounds.west)
                .lte("longitude", value: bounds.east)
        }
        return try await query.execute().value
    }

    /// Anuncio con los datos de su propiedad, o nil si ya no existe.
    func getListing(id: String) async throws -> ListingWithProperty? {
        let client = await provider.awaitClient()
        let result: [ListingWithProperty] = try await client
            .from("listings_with_properties")
            .select()
            .eq("id", value: id.lowercased())
            .limit(1)
            .execute()
            .value
        return result.first
    }
    
     
    func getSharedServices(id: String) async throws  -> [ListingSharedService]{
        let client = await provider.awaitClient()
        let services : [ListingSharedService] =
        try await client.from("listing_shared_services").select().eq("listing_id", value: id).execute().value
        
        return services
    }
    
    func getRules(id: String) async throws  -> [ListingRule]{
        let client = await provider.awaitClient()
        let services : [ListingRule] =
        try await client.from("listing_rules").select().eq("listing_id", value: id).execute().value
        
        return services
    }
    
    func getNearbyPlaces(id: String) async throws  -> [ListingNearbyPlace]{
        let client = await provider.awaitClient()
        let services : [ListingNearbyPlace] =
        try await client.from("listing_nearby_places").select().eq("listing_id", value: id).execute().value
        
        return services
    }
    
    func getAmenities(id: String) async throws  -> [ListingAmenity]{
        let client = await provider.awaitClient()
        let services : [ListingAmenity] =
        try await client.from("listing_amenities").select().eq("listing_id", value: id).execute().value
        
        return services
    }
}
