//
//  SupabaseRepository+Payments.swift
//  TrustedRoomie
//

import Foundation
import Supabase

/// Motivos por los que el servidor rechaza un cambio en un pago. El `rawValue` es el texto que envían
/// `create_shared_payment`, `report_payment` y `review_payment`.
nonisolated public enum PaymentError: String, LocalizedError, CaseIterable {
    case notAuthenticated = "not_authenticated"
    case notAllowed = "not_allowed"
    case invalidName = "invalid_name"
    case invalidAmount = "invalid_amount"
    case invalidDate = "invalid_date"
    case noTenants = "no_tenants"
    case alreadyReported = "already_reported"
    case notReported = "not_reported"
    /// Cualquier otro fallo, como la red. No lo envía el servidor.
    case generic

    public var errorDescription: String? {
        L10n.string("payments.error.\(rawValue)")
    }
}

/// Los clientes solo leen las tablas de pagos; las escrituras pasan por funciones del servidor.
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

    /// Los parámetros no tienen valor por defecto en el servidor: un null también debe enviarse.
    private func callPayment(_ function: String, _ params: [String: AnyJSON]) async throws {
        let client = await provider.awaitClient()
        try await Self.translatingErrors(to: PaymentError.self) {
            try await client.rpc(function, params: params).execute()
        }
    }
}
