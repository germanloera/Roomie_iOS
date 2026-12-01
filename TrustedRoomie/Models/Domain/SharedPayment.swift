//
//  SharedPayment.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de pago compartido correspondiente a la tabla `shared_payments` en Supabase.
nonisolated public struct SharedPayment: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var createdByUserId: String
    public var name: String
    public var totalAmount: Double
    public var dueDate: String
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case createdByUserId = "created_by_user_id"
        case name
        case totalAmount = "total_amount"
        case dueDate = "due_date"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        propertyId: String = "",
        createdByUserId: String = "",
        name: String = "",
        totalAmount: Double = 0,
        dueDate: String = "",
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.propertyId = propertyId
        self.createdByUserId = createdByUserId
        self.name = name
        self.totalAmount = totalAmount
        self.dueDate = dueDate
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
