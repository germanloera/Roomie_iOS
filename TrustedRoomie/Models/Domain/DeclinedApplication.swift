//
//  DeclinedApplication.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de postulación rechazada correspondiente a la tabla `declined_applications` en Supabase.
nonisolated public struct DeclinedApplication: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var applicationId: String?
    public var listingId: String
    public var titularUserId: String
    public var applicantUserId: String
    public var reasonNotice: String
    public var declinedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case applicationId = "application_id"
        case listingId = "listing_id"
        case titularUserId = "titular_user_id"
        case applicantUserId = "applicant_user_id"
        case reasonNotice = "reason_notice"
        case declinedAt = "declined_at"
    }

    public init(
        id: String = "",
        applicationId: String? = nil,
        listingId: String = "",
        titularUserId: String = "",
        applicantUserId: String = "",
        reasonNotice: String = "",
        declinedAt: String = ""
    ) {
        self.id = id
        self.applicationId = applicationId
        self.listingId = listingId
        self.titularUserId = titularUserId
        self.applicantUserId = applicantUserId
        self.reasonNotice = reasonNotice
        self.declinedAt = declinedAt
    }

    public func copy(
        id: String? = nil,
        applicationId: String? = nil,
        listingId: String? = nil,
        titularUserId: String? = nil,
        applicantUserId: String? = nil,
        reasonNotice: String? = nil,
        declinedAt: String? = nil
    ) -> DeclinedApplication {
        DeclinedApplication(
            id: id ?? self.id,
            applicationId: applicationId ?? self.applicationId,
            listingId: listingId ?? self.listingId,
            titularUserId: titularUserId ?? self.titularUserId,
            applicantUserId: applicantUserId ?? self.applicantUserId,
            reasonNotice: reasonNotice ?? self.reasonNotice,
            declinedAt: declinedAt ?? self.declinedAt
        )
    }
}
