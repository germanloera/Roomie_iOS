//
//  SupabaseRepository+Roomies.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Errores propios de las escrituras de Roomies.
nonisolated public enum RoomiesError: LocalizedError {
    /// El UPDATE no afectó ninguna fila (por ejemplo, bloqueado por RLS).
    case occupancyNotUpdated
    /// El usuario ya reseñó a este inquilino en la propiedad.
    case alreadyReviewed

    public var errorDescription: String? {
        switch self {
        case .occupancyNotUpdated:
            return String(localized: "roomies.error.occupancy_not_updated")
        case .alreadyReviewed:
            return String(localized: "roomies.error.already_reviewed")
        }
    }
}

public extension SupabaseRepository {
    private static var occupantColumns: String { "*, users:user_profiles!user_id(name, nickname)" }

    private static var currentStatuses: [String] {
        [OccupantStatusEnum.activo.rawValue, OccupantStatusEnum.salidaPropuesta.rawValue]
    }

    /// Ocupación vigente del usuario. Incluye `salida_propuesta` para que no pierda su propiedad
    /// después de solicitar la salida. Si tiene varias, prefiere la activa y más reciente.
    func getUserOccupancy(userId: String) async throws -> HouseOccupant? {
        let client = await provider.awaitClient()
        let occupancies: [HouseOccupant] = try await client
            .from("house_occupants")
            .select()
            .eq("user_id", value: userId)
            .in("status", values: Self.currentStatuses)
            .order("status", ascending: true) // orden del enum: activo, salida_propuesta
            .order("joined_at", ascending: false)
            .limit(1)
            .execute()
            .value
        return occupancies.first
    }

    /// Registra al usuario como titular de la propiedad. Si ya tiene una ocupación vigente no hace nada:
    /// la app supone que cada usuario vive en una sola propiedad.
    func addTitularOccupant(propertyId: String, userId: String) async throws {
        guard try await getUserOccupancy(userId: userId) == nil else { return }

        let client = await provider.awaitClient()
        let occupant = NewHouseOccupant(propertyId: propertyId, userId: userId, role: .leaseholder)
        try await client.from("house_occupants").insert(occupant).execute()
    }

    func getPropertySummary(id: String) async throws -> PropertySummary {
        let client = await provider.awaitClient()
        return try await client
            .from("properties")
            .select("id, name, zone, city")
            .eq("id", value: id)
            .single()
            .execute()
            .value
    }

    func getCurrentOccupants(propertyId: String) async throws -> [HouseOccupant] {
        let client = await provider.awaitClient()
        return try await client
            .from("house_occupants")
            .select(Self.occupantColumns)
            .eq("property_id", value: propertyId)
            .in("status", values: Self.currentStatuses)
            .order("joined_at", ascending: true)
            .execute()
            .value
    }

    func getPastOccupants(propertyId: String) async throws -> [HouseOccupant] {
        let client = await provider.awaitClient()
        return try await client
            .from("house_occupants")
            .select(Self.occupantColumns)
            .eq("property_id", value: propertyId)
            .eq("status", value: OccupantStatusEnum.finalizado.rawValue)
            .order("exit_date", ascending: false)
            .execute()
            .value
    }

    /// Solicitud pendiente más reciente del inquilino en la propiedad, o nil.
    func getPendingExitRequest(propertyId: String, tenantUserId: String) async throws -> ExitRequest? {
        let client = await provider.awaitClient()
        let requests: [ExitRequest] = try await client
            .from("exit_requests")
            .select()
            .eq("property_id", value: propertyId)
            .eq("tenant_user_id", value: tenantUserId)
            .eq("status", value: ExitRequestStatusEnum.pendiente.rawValue)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value
        return requests.first
    }

    func createExitRequest(_ request: NewExitRequest) async throws {
        let client = await provider.awaitClient()
        try await client.from("exit_requests").insert(request).execute()
    }

    /// Pasa la ocupación de `activo` a `salida_propuesta`. Un UPDATE bloqueado por RLS afecta cero filas
    /// sin error, así que se comprueba la fila devuelta. Si ya estaba en `salida_propuesta`, es éxito.
    func markOccupantExitProposed(occupantId: String) async throws {
        let client = await provider.awaitClient()
        let updated: [HouseOccupant] = try await client
            .from("house_occupants")
            .update(["status": OccupantStatusEnum.salidaPropuesta.rawValue])
            .eq("id", value: occupantId)
            .eq("status", value: OccupantStatusEnum.activo.rawValue)
            .select()
            .execute()
            .value
        guard updated.isEmpty else { return }

        let current: [HouseOccupant] = try await client
            .from("house_occupants")
            .select()
            .eq("id", value: occupantId)
            .execute()
            .value
        guard current.first?.status == .salidaPropuesta else {
            throw RoomiesError.occupancyNotUpdated
        }
    }

    /// Reseñas escritas por el usuario en la propiedad.
    func getReviewsWritten(propertyId: String, authorUserId: String) async throws -> [Review] {
        let client = await provider.awaitClient()
        return try await client
            .from("reviews")
            .select()
            .eq("property_id", value: propertyId)
            .eq("author_user_id", value: authorUserId)
            .execute()
            .value
    }

    /// Promedio de estrellas recibidas por el usuario, o nil si no tiene reseñas.
    func getAverageStars(userId: String) async throws -> Double? {
        struct StarsRow: Decodable { let stars: Int }

        let client = await provider.awaitClient()
        let rows: [StarsRow] = try await client
            .from("reviews")
            .select("stars")
            .eq("target_user_id", value: userId)
            .execute()
            .value
        guard !rows.isEmpty else { return nil }
        return Double(rows.reduce(0) { $0 + $1.stars }) / Double(rows.count)
    }

    func createReview(_ review: NewReview) async throws {
        let client = await provider.awaitClient()
        try await client.from("reviews").insert(review).execute()
    }
}
