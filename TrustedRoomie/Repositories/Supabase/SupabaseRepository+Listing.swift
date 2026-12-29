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

    func saveListingPhotos(photos: [ListingPhoto]) async throws {
        let client = await provider.awaitClient()
        try await client.from("listing_photos").insert(photos).execute()
    }

    func getListingRow(id: String) async throws -> Listing {
        let client = await provider.awaitClient()
        return try await client.from("listings").select().eq("id", value: id).single().execute().value
    }

    func getPropertyRow(id: String) async throws -> Property {
        let client = await provider.awaitClient()
        return try await client.from("properties").select().eq("id", value: id).single().execute().value
    }

    /// Id del anuncio más reciente de la propiedad, o nil si no tiene.
    func getPropertyListingId(propertyId: String) async throws -> String? {
        struct Row: Decodable { let id: String }

        let client = await provider.awaitClient()
        let rows: [Row] = try await client
            .from("listings")
            .select("id")
            .eq("property_id", value: propertyId)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value
        return rows.first?.id
    }

    /// Anuncios del titular, sin importar su estado.
    func getOwnListings(userId: String) async throws -> [ListingWithProperty] {
        let client = await provider.awaitClient()
        return try await client
            .from("listings_with_properties")
            .select()
            .eq("userid", value: userId)
            .execute()
            .value
    }

    // RLS ignora sin error los cambios no permitidos; en ese caso `single` falla.

    func updateProperty(_ property: Property) async throws -> Property {
        let client = await provider.awaitClient()
        let changes: [String: AnyJSON] = [
            "name": .string(property.name),
            "exact_address": .string(property.exactAddress),
            "address2": .string(property.address2),
            "zone": .string(property.zone),
            "city": .string(property.city),
            "state": .string(property.state),
            "zip": .string(property.zip),
            "latitude": property.latitude.map(AnyJSON.double) ?? .null,
            "longitude": property.longitude.map(AnyJSON.double) ?? .null
        ]
        return try await client.from("properties")
            .update(changes)
            .eq("id", value: property.id.orEmpty)
            .select()
            .single()
            .execute()
            .value
    }

    func setOwnerLivesInProperty(_ lives: Bool, propertyId: String) async throws -> Property {
        let client = await provider.awaitClient()
        return try await client.from("properties")
            .update(["owner_lives_in_property": lives])
            .eq("id", value: propertyId)
            .select()
            .single()
            .execute()
            .value
    }

    func updateListing(_ listing: Listing) async throws -> Listing {
        let client = await provider.awaitClient()
        let changes: [String: AnyJSON] = [
            "title": .string(listing.title),
            "price": .double(listing.price),
            "size_description": .string(listing.sizeDescription),
            "rooms_count": .integer(listing.roomsCount),
            "status": .string(listing.status.rawValue),
            // Se envía null para quitar la portada cuando ya no hay fotos.
            "cover_photo_url": listing.coverPhotoUrl.map(AnyJSON.string) ?? .null
        ]
        return try await client.from("listings")
            .update(changes)
            .eq("id", value: listing.id.orEmpty)
            .select()
            .single()
            .execute()
            .value
    }

    /// La base borra en cascada fotos, servicios, reglas, amenidades y lugares. La propiedad se conserva.
    func deleteListing(id: String) async throws {
        let client = await provider.awaitClient()
        let _: Listing = try await client.from("listings")
            .delete()
            .eq("id", value: id)
            .select()
            .single()
            .execute()
            .value
    }

    /// Borra las filas del anuncio en `table` que no están en `keepIds`.
    func deleteOtherListingRows(table: String, listingId: String, keepIds: [String]) async throws {
        let client = await provider.awaitClient()
        var query = client.from(table).delete().eq("listing_id", value: listingId)
        if !keepIds.isEmpty { query = query.notIn("id", values: keepIds) }
        try await query.execute()
    }
}
