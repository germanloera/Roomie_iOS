//
//  SupabaseRepository+Roomies.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Errores propios de las escrituras de Roomies.
nonisolated public enum RoomiesError: LocalizedError {
    /// El usuario ya dejó esta reseña.
    case alreadyReviewed

    public var errorDescription: String? {
        switch self {
        case .alreadyReviewed:
            return String(localized: "roomies.error.already_reviewed")
        }
    }
}

/// Motivos por los que el servidor rechaza un paso de la salida. El `rawValue` es el texto que envían
/// `request_exit`, `respond_exit` y `complete_exit`.
nonisolated public enum ExitError: String, LocalizedError, CaseIterable {
    case notAuthenticated = "not_authenticated"
    case notAllowed = "not_allowed"
    case invalidReason = "invalid_reason"
    case invalidDate = "invalid_date"
    case pending = "exit_pending"
    case notPending = "exit_not_pending"
    case notAgreed = "exit_not_agreed"
    case tooEarly = "exit_too_early"
    /// Cualquier otro fallo, como la red. No lo envía el servidor.
    case generic

    public var errorDescription: String? {
        L10n.string("roomies.exit_error.\(rawValue)")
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
            .select("id, name, zone, city, owner_lives_in_property")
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

    /// Números de quienes viven en la casa y decidieron compartirlos, incluido el propio usuario.
    func getHouseContacts(propertyId: String) async throws -> [HouseContact] {
        let client = await provider.awaitClient()
        return try await client
            .rpc("get_house_contacts", params: ["p_property_id": propertyId])
            .execute()
            .value
    }

    /// Salidas sin finalizar: pendientes, o acordadas que aún no se confirman.
    /// El servidor limita las filas: el titular ve las de su casa y el inquilino solo la suya.
    func getOpenExitRequests(propertyId: String) async throws -> [ExitRequest] {
        let client = await provider.awaitClient()
        return try await client
            .from("exit_requests")
            .select()
            .eq("property_id", value: propertyId)
            .in("status", values: [ExitRequestStatusEnum.pendiente.rawValue, ExitRequestStatusEnum.acordada.rawValue])
            .is("confirmed_at", value: nil)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    /// `exitDate` (`yyyy-MM-dd`) solo la envía el titular.
    func requestExit(occupantId: String, reason: String, exitDate: String?) async throws {
        try await callExit("request_exit", [
            "p_occupant_id": .string(occupantId),
            "p_reason": .string(reason),
            "p_exit_date": exitDate.map(AnyJSON.string) ?? .null
        ])
    }

    /// Acepta, rechaza o cancela. `exitDate` solo la envía el titular al aceptar.
    func respondExit(id: String, accept: Bool, exitDate: String?) async throws {
        try await callExit("respond_exit", [
            "p_request_id": .string(id),
            "p_accept": .bool(accept),
            "p_exit_date": exitDate.map(AnyJSON.string) ?? .null
        ])
    }

    /// El servidor termina la ocupación, cambia el rol y saca a la persona de los chats grupales de la casa.
    func completeExit(id: String) async throws {
        try await callExit("complete_exit", ["p_request_id": .string(id)])
    }

    /// Los parámetros no tienen valor por defecto en el servidor: un null también debe enviarse.
    private func callExit(_ function: String, _ params: [String: AnyJSON]) async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: ExitError.self) {
            try await client.rpc(function, params: params).execute()
        }
    }

    /// Casas donde vive o vivió como inquilino, de la más reciente a la más antigua.
    /// Es una función porque quien ya se mudó no puede leer `properties`.
    func getResidences() async throws -> [Residence] {
        let client = await provider.awaitClient()
        return try await client.rpc("get_my_residences").execute().value
    }

    /// Reseñas escritas por el usuario.
    func getReviewsWritten(authorUserId: String) async throws -> [Review] {
        let client = await provider.awaitClient()
        return try await client
            .from("reviews")
            .select()
            .eq("author_user_id", value: authorUserId)
            .execute()
            .value
    }

    func createReview(_ review: NewReview) async throws {
        let client = await provider.awaitClient()
        do {
            try await client.from("reviews").insert(review).execute()
        } catch let error as PostgrestError where error.code == "23505" {
            // Índice único: se envió desde otro dispositivo.
            throw RoomiesError.alreadyReviewed
        }
    }
}
