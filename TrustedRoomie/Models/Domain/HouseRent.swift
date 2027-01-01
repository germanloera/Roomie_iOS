//
//  HouseRent.swift
//  TrustedRoomie
//

import Foundation

/// Renta mensual de la casa, de la tabla `house_rents`.
nonisolated public struct HouseRent: Codable, Hashable, Sendable {
    public var propertyId: String
    public var total: Double
    public var dueDay: Int
    /// Primer mes que se cobra, `yyyy-MM-01`.
    public var firstMonth: String

    enum CodingKeys: String, CodingKey {
        case propertyId = "property_id"
        case total
        case dueDay = "due_day"
        case firstMonth = "first_month"
    }
}

/// Monto propio de alguien desde un mes, de la tabla `house_rent_amounts`. Sin monto, vuelve a la parte igual.
nonisolated public struct HouseRentAmount: Codable, Hashable, Sendable {
    public var userId: String
    public var fromMonth: String
    public var amount: Double?

    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case fromMonth = "from_month"
        case amount
    }
}
