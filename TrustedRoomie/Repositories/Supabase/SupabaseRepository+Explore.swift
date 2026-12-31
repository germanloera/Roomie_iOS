//
//  SupabaseRepository+Explore.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/4/26.
//
import Supabase
import Foundation

public extension SupabaseRepository {

    /// Ciudades con anuncios disponibles. No requiere sesión.
    func getAvailableCities() async throws -> [CityPlaces] {
        let client = await provider.awaitClient()
        return try await client.from("available_cities").select().execute().value
    }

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
        if let text = search.text {
            let pattern = ListingSearch.accentPattern(text)
            // Un texto no está limitado a una zona.
            return try await query
                .or("name.ilike.\(pattern),zone.ilike.\(pattern),city.ilike.\(pattern)")
                .limit(100)
                .execute()
                .value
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

    /// Fotos del anuncio, con la portada primero.
    func getListingPhotos(id: String) async throws -> [ListingPhoto] {
        let client = await provider.awaitClient()
        return try await client
            .from("listing_photos")
            .select()
            .eq("listing_id", value: id)
            .order("is_cover", ascending: false)
            .order("display_order", ascending: true)
            .execute()
            .value
    }

    /// Reseñas del titular y del lugar, de la más reciente a la más antigua. Requiere sesión.
    func getListingReviews(propertyId: String) async throws -> [ListingReview] {
        let client = await provider.awaitClient()
        return try await client
            .from("reviews")
            .select("id, target_type, stars, comment, users:user_profiles!author_user_id(name, nickname)")
            .eq("property_id", value: propertyId)
            .in("target_type", values: [ReviewTargetTypeEnum.titular.rawValue, ReviewTargetTypeEnum.lugar.rawValue])
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    /// Titular de la propiedad, o nil si no se puede leer. Requiere sesión.
    /// Se lee desde `listings` porque `properties` solo está abierta para quienes viven en ella.
    func getListingOwner(propertyId: String) async throws -> ListingOwner? {
        struct Row: Decodable { let users: ListingOwner? }

        let client = await provider.awaitClient()
        let rows: [Row] = try await client
            .from("listings")
            .select("users:user_profiles!titular_user_id(name, nickname, verified)")
            .eq("property_id", value: propertyId)
            .limit(1)
            .execute()
            .value
        return rows.first?.users
    }
}
