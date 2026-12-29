//
//  SupabaseRepository+Agenda.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Eventos y tareas de la casa. Los pendientes se leen en `SupabaseRepository+Home`.
public extension SupabaseRepository {
    /// Los últimos 5 eventos completados o de días anteriores.
    func getCompletedEvents(propertyId: String) async throws -> [Event] {
        let client = await provider.awaitClient()
        return try await client
            .from("events")
            .select()
            .eq("property_id", value: propertyId)
            .or("is_completed.eq.true,event_date.lt.\(Date.now.sqlDay)")
            .order("event_date", ascending: false)
            .limit(5)
            .execute()
            .value
    }

    /// Las últimas 5 tareas finalizadas.
    func getCompletedTasks(propertyId: String) async throws -> [HouseTask] {
        let client = await provider.awaitClient()
        return try await client
            .from("tasks")
            .select("*, users:user_profiles!assigned_to_user_id(name, nickname)")
            .eq("property_id", value: propertyId)
            .eq("done", value: true)
            .order("done_at", ascending: false)
            .limit(5)
            .execute()
            .value
    }

    /// `date` es `yyyy-MM-dd` y `time`, `HH:mm`.
    func createEvent(propertyId: String, userId: String, title: String, date: String, time: String) async throws {
        let client = await provider.awaitClient()
        try await client.from("events").insert([
            "property_id": propertyId,
            "created_by_user_id": userId,
            "title": title,
            "event_date": date,
            "event_time": time
        ]).execute()
    }

    func createTask(propertyId: String, title: String, assignedToUserId: String) async throws {
        let client = await provider.awaitClient()
        try await client.from("tasks").insert([
            "property_id": propertyId,
            "title": title,
            "assigned_to_user_id": assignedToUserId
        ]).execute()
    }

    func setTaskDone(id: String, done: Bool) async throws {
        let client = await provider.awaitClient()
        let changes: [String: AnyJSON] = [
            "done": .bool(done),
            "done_at": done ? .string(Date.now.formatted(.iso8601)) : .null
        ]
        try await client.from("tasks").update(changes).eq("id", value: id).execute()
    }

    func deleteEvent(id: String) async throws {
        let client = await provider.awaitClient()
        try await client.from("events").delete().eq("id", value: id).execute()
    }

    func deleteTask(id: String) async throws {
        let client = await provider.awaitClient()
        try await client.from("tasks").delete().eq("id", value: id).execute()
    }
}
