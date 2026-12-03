//
//  ListingRule.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/30/26.
//

import Foundation

/// Entidad de regla de publicación correspondiente a la tabla `listing_rules` en Supabase.
nonisolated public struct ListingRule: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var listingId: String
    public var ruleText: String
    public var displayOrder: Int

    enum CodingKeys: String, CodingKey {
        case id
        case listingId = "listing_id"
        case ruleText = "rule_text"
        case displayOrder = "display_order"
    }

    public init(
        id: String = "",
        listingId: String = "",
        ruleText: String = "",
        displayOrder: Int
    ) {
        self.id = id
        self.listingId = listingId
        self.ruleText = ruleText
        self.displayOrder = displayOrder
    }

    public func copy(
        id: String? = nil,
        listingId: String? = nil,
        ruleText: String? = nil,
        displayOrder: Int? = nil
    ) -> ListingRule {
        ListingRule(
            id: id ?? self.id,
            listingId: listingId ?? self.listingId,
            ruleText: ruleText ?? self.ruleText,
            displayOrder: displayOrder ?? self.displayOrder
        )
    }
}
