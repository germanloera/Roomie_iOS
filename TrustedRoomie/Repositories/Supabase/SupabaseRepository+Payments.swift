//
//  SupabaseRepository+Payments.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Motivos por los que el servidor rechaza un cambio en un pago. El `rawValue` es el texto que envían
/// `create_shared_payment`, `report_payment`, `review_payment`, `delete_shared_payment` y las funciones de la renta.
nonisolated public enum PaymentError: String, LocalizedError, CaseIterable {
    case notAuthenticated = "not_authenticated"
    case notAllowed = "not_allowed"
    case invalidName = "invalid_name"
    case invalidAmount = "invalid_amount"
    case invalidDate = "invalid_date"
    case noTenants = "no_tenants"
    case alreadyReported = "already_reported"
    case notReported = "not_reported"
    case nothingToPay = "nothing_to_pay"
    case rentBelowCustom = "rent_below_custom"
    case paymentInUse = "payment_in_use"
    /// Cualquier otro fallo, como la red. No lo envía el servidor.
    case generic

    public var errorDescription: String? {
        L10n.string("payments.error.\(rawValue)")
    }
}

/// Motivos por los que el servidor rechaza un cambio en un incidente. El `rawValue` es el texto que envían
/// `create_incident` y `resolve_incident`.
nonisolated public enum IncidentError: String, LocalizedError, CaseIterable {
    case notAuthenticated = "not_authenticated"
    case notAllowed = "not_allowed"
    case invalidTitle = "invalid_title"
    case invalidCategory = "invalid_category"
    case invalidDescription = "invalid_description"
    case alreadyResolved = "already_resolved"

    public var errorDescription: String? {
        L10n.string("incidents.error.\(rawValue)")
    }
}

/// Los clientes solo leen las tablas de pagos e incidentes; las escrituras pasan por funciones del servidor.
public extension SupabaseRepository {

    /// Partes de todos los gastos de la propiedad.
    func getPaymentShares(propertyId: String) async throws -> [SharedPaymentShare] {
        let client = await provider.awaitClient()
        return try await client
            .from("shared_payment_shares")
            // La tabla no tiene property_id: se filtra por el gasto.
            .select("*, shared_payments!inner(property_id)")
            .eq("shared_payments.property_id", value: propertyId)
            .order("user_id", ascending: true) // sin orden, la fila que se actualiza cambia de lugar
            .execute()
            .value
    }

    /// Repetir la llamada con el mismo `id` no duplica el gasto. `dueDate` es `yyyy-MM-dd`.
    func createSharedPayment(id: String, propertyId: String, name: String, total: Decimal, dueDate: String) async throws {
        try await callPayment("create_shared_payment", [
            "p_id": .string(id.lowercased()),
            "p_property_id": .string(propertyId),
            "p_name": .string(name),
            // Como texto: AnyJSON solo admite Double. `description` siempre usa punto decimal.
            "p_total": .string(total.description),
            "p_due_date": .string(dueDate)
        ])
    }

    /// `evidencePath` es la ruta del comprobante en su bucket, si se adjuntó uno.
    func reportPayment(shareId: String, evidencePath: String?) async throws {
        let fileName = evidencePath.map { ($0 as NSString).lastPathComponent }
        try await callPayment("report_payment", [
            "p_share_id": .string(shareId),
            "p_evidence_path": evidencePath.map(AnyJSON.string) ?? .null,
            "p_file_name": fileName.map(AnyJSON.string) ?? .null
        ])
    }

    /// Valida el pago o lo devuelve a pendiente.
    func reviewPayment(shareId: String, accept: Bool) async throws {
        try await callPayment("review_payment", ["p_share_id": .string(shareId), "p_accept": .bool(accept)])
    }

    /// Elimina el gasto con sus partes. La renta no se puede eliminar.
    func deleteSharedPayment(id: String) async throws {
        try await callPayment("delete_shared_payment", ["p_id": .string(id)])
    }

    // MARK: - Renta

    /// Nil si el titular aún no la configura.
    func getHouseRent(propertyId: String) async throws -> HouseRent? {
        let client = await provider.awaitClient()
        let rents: [HouseRent] = try await client
            .from("house_rents").select().eq("property_id", value: propertyId).execute().value
        return rents.first
    }

    func getRentAmounts(propertyId: String) async throws -> [HouseRentAmount] {
        let client = await provider.awaitClient()
        return try await client
            .from("house_rent_amounts").select().eq("property_id", value: propertyId)
            .order("from_month", ascending: true).execute().value
    }

    /// `amounts` lleva los montos propios por usuario; quien no aparece paga parte igual.
    func setHouseRent(propertyId: String, total: Decimal, dueDay: Int, amounts: [String: Decimal]) async throws {
        try await callPayment("set_house_rent", [
            "p_property_id": .string(propertyId),
            "p_total": .string(total.description),
            "p_due_day": .integer(dueDay),
            "p_amounts": .object(Dictionary(uniqueKeysWithValues: amounts.map { ($0.lowercased(), .string($1.description)) }))
        ])
    }

    /// Lo que le tocaría a una persona más. Nil si la casa no tiene renta.
    func getRentEqualShare(propertyId: String) async throws -> Double? {
        let client = await provider.awaitClient()
        return try await client.rpc("rent_equal_share", params: ["p_property_id": propertyId]).execute().value
    }

    /// Crea la parte propia de un mes futuro. Repetir la llamada no la duplica.
    func advanceRent(propertyId: String, month: String) async throws {
        try await callPayment("advance_rent", ["p_property_id": .string(propertyId), "p_month": .string(month)])
    }

    func exemptRent(propertyId: String, userId: String, month: String) async throws {
        try await callPayment("exempt_rent", [
            "p_property_id": .string(propertyId), "p_user_id": .string(userId), "p_month": .string(month)
        ])
    }

    /// Cierra lo que quedó debiendo alguien que ya no vive en la casa.
    func settleShare(id: String) async throws {
        try await callPayment("settle_share", ["p_share_id": .string(id)])
    }

    // MARK: - Incidentes

    /// Repetir la llamada con el mismo `id` no duplica el incidente.
    func createIncident(id: String, propertyId: String, title: String, category: IncidentCategoryEnum, description: String) async throws {
        try await callIncident("create_incident", [
            "p_id": .string(id.lowercased()),
            "p_property_id": .string(propertyId),
            "p_title": .string(title),
            "p_category": .string(category.rawValue),
            "p_description": .string(description)
        ])
    }

    func resolveIncident(id: String) async throws {
        try await callIncident("resolve_incident", ["p_incident_id": .string(id)])
    }

    private func callIncident(_ function: String, _ params: [String: AnyJSON]) async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: IncidentError.self) {
            try await client.rpc(function, params: params).execute()
        }
    }

    /// Los parámetros no tienen valor por defecto en el servidor: un null también debe enviarse.
    private func callPayment(_ function: String, _ params: [String: AnyJSON]) async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: PaymentError.self) {
            try await client.rpc(function, params: params).execute()
        }
    }
}
