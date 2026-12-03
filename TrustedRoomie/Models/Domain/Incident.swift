//
//  Incident.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de incidente correspondiente a la tabla `incidents` en Supabase.
nonisolated public struct Incident: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var propertyId: String
    public var reportedByUserId: String
    public var title: String
    public var category: IncidentCategoryEnum
    public var description: String
    public var status: IncidentStatusEnum
    public var paymentMode: IncidentPaymentModeEnum
    public var amount: Double?
    public var dueDate: String?
    public var frequency: IncidentFrequencyEnum?
    public var occurrences: Int?
    public var resolvedAt: String?
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case reportedByUserId = "reported_by_user_id"
        case title
        case category
        case description
        case status
        case paymentMode = "payment_mode"
        case amount
        case dueDate = "due_date"
        case frequency
        case occurrences
        case resolvedAt = "resolved_at"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        propertyId: String = "",
        reportedByUserId: String = "",
        title: String = "",
        category: IncidentCategoryEnum = .accidente,
        description: String = "",
        status: IncidentStatusEnum = .abierto,
        paymentMode: IncidentPaymentModeEnum = .ninguno,
        amount: Double? = nil,
        dueDate: String? = nil,
        frequency: IncidentFrequencyEnum? = nil,
        occurrences: Int? = nil,
        resolvedAt: String? = nil,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.propertyId = propertyId
        self.reportedByUserId = reportedByUserId
        self.title = title
        self.category = category
        self.description = description
        self.status = status
        self.paymentMode = paymentMode
        self.amount = amount
        self.dueDate = dueDate
        self.frequency = frequency
        self.occurrences = occurrences
        self.resolvedAt = resolvedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public func copy(
        id: String? = nil,
        propertyId: String? = nil,
        reportedByUserId: String? = nil,
        title: String? = nil,
        category: IncidentCategoryEnum? = nil,
        description: String? = nil,
        status: IncidentStatusEnum? = nil,
        paymentMode: IncidentPaymentModeEnum? = nil,
        amount: Double? = nil,
        dueDate: String? = nil,
        frequency: IncidentFrequencyEnum? = nil,
        occurrences: Int? = nil,
        resolvedAt: String? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> Incident {
        Incident(
            id: id ?? self.id,
            propertyId: propertyId ?? self.propertyId,
            reportedByUserId: reportedByUserId ?? self.reportedByUserId,
            title: title ?? self.title,
            category: category ?? self.category,
            description: description ?? self.description,
            status: status ?? self.status,
            paymentMode: paymentMode ?? self.paymentMode,
            amount: amount ?? self.amount,
            dueDate: dueDate ?? self.dueDate,
            frequency: frequency ?? self.frequency,
            occurrences: occurrences ?? self.occurrences,
            resolvedAt: resolvedAt ?? self.resolvedAt,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
