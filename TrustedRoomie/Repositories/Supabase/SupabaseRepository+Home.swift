//
//  SupabaseRepository+Home.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/23/26.
//

import Foundation
import Supabase

/// Consultas del Home tab.
public extension SupabaseRepository {

    /// Eventos de hoy en adelante que no se han completado.
    func getUpcomingEvents(propertyId: String) async throws -> [Event] {
        let client = await provider.awaitClient()
        let result: [Event] = try await client
            .from("events")
            .select()
            .eq("property_id", value: propertyId)
            .eq("is_completed", value: false)
            .gte("event_date", value: Date.now.sqlDay)
            .order("event_date")
            .order("event_time")
            .execute()
            .value

        return result
    }

    /// Tareas pendientes de la propiedad, con el usuario asignado embebido en `users`.
    func getUncompletedTasks(propertyId: String) async throws -> [HouseTask] {
        let client = await provider.awaitClient()
        let result: [HouseTask] = try await client
            .from("tasks")
            .select("*, users:user_profiles!assigned_to_user_id(name, nickname)")
            .eq("property_id", value: propertyId)
            .eq("done", value: false)
            .order("created_at")
            .execute()
            .value

        return result
    }

    /// Pagos compartidos de la propiedad.
    func getUpcomingPayments(propertyId: String) async throws -> [SharedPayment] {
        let client = await provider.awaitClient()
        let result: [SharedPayment] = try await client
            .from("shared_payments")
            .select()
            .eq("property_id", value: propertyId)
            .execute()
            .value

        return result
    }

    /// Incidentes de la propiedad, primero los más recientes: Inicio muestra el título del primero.
    func getIncidents(propertyId: String) async throws -> [Incident] {
        let client = await provider.awaitClient()
        let result: [Incident] = try await client
            .from("incidents")
            .select()
            .eq("property_id", value: propertyId)
            .order("created_at", ascending: false)
            .execute()
            .value

        return result
    }

    /// Invitaciones del listing (no de la propiedad), con el usuario invitado embebido en `users`.
    func getInvitations(listingId: String) async throws -> [Invitation] {
        let client = await provider.awaitClient()
        let result: [Invitation] = try await client
            .from("invitations")
            .select("*, users:user_profiles!recipient_user_id(name, nickname)")
            .eq("listing_id", value: listingId)
            .execute()
            .value

        return result
    }

    /// Listing más reciente del titular, o `nil` si todavía no tiene ninguno.
    func getLeaseHolderCurrentListing(userId: String) async throws -> Listing? {
        let client = await provider.awaitClient()
        let result: [Listing] = try await client
            .from("listings")
            .select()
            .eq("titular_user_id", value: userId)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value

        return result.first
    }
}
