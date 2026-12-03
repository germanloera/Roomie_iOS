//
//  Application.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de postulación correspondiente a la tabla `applications` en Supabase.
nonisolated public struct Application: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var listingId: String
    public var applicantUserId: String
    public var status: ApplicationStatusEnum
    public var createdAt: String
    public var updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case applicantUserId = "applicant_user_id"
        case status
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    public init(
        id: String = "",
        listingId: String = "",
        applicantUserId: String = "",
        status: ApplicationStatusEnum = .contactado,
        createdAt: String = "",
        updatedAt: String = ""
    ) {
        self.id = id
        self.listingId = listingId
        self.applicantUserId = applicantUserId
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public func copy(
        id: String? = nil,
        listingId: String? = nil,
        applicantUserId: String? = nil,
        status: ApplicationStatusEnum? = nil,
        createdAt: String? = nil,
        updatedAt: String? = nil
    ) -> Application {
        Application(
            id: id ?? self.id,
            listingId: listingId ?? self.listingId,
            applicantUserId: applicantUserId ?? self.applicantUserId,
            status: status ?? self.status,
            createdAt: createdAt ?? self.createdAt,
            updatedAt: updatedAt ?? self.updatedAt
        )
    }
}
