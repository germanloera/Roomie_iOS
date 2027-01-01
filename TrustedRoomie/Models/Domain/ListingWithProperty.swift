//
//  ListingWithProperty.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/5/26.
//

import Foundation
import MapKit

/// Modelo combinado de publicación con datos de propiedad y usuario.
nonisolated public struct ListingWithProperty: Codable, Identifiable, Hashable, Sendable {
    public var id: String? = nil
    public var propertyId: String? = nil
    public var name: String? = nil
    /// nil si el servidor no la envía (candado opcional de `fix_exposed_address.sql`).
    public var exactAddress: String? = nil
    public var zone: String? = nil
    public var city: String? = nil
    public var state: String? = nil
    public var price: Double? = nil
    public var currency: String? = nil
    public var description: String? = nil
    public var roomsCount: Int? = nil
    public var status: ListingStatusEnum? = nil
    public var coverPhotoUrl: String? = nil
    public var countryCode: String? = nil
    public var latitude: Double? = nil
    public var longitude: Double? = nil
    public var userId: String? = nil
    public var nickname: String? = nil
    /// Lugares libres. Sin ninguno, `status` llega como oculto aunque el titular no lo haya ocultado.
    public var availableSpots: Int? = nil

    public var isFull: Bool { availableSpots == 0 }

    /// Auth entrega el UUID en mayúsculas y la base en minúsculas. Sin sesión, `userId` llega nil.
    public func isOwned(by userId: String?) -> Bool {
        guard let owner = self.userId, let userId else { return false }
        return owner.lowercased() == userId.lowercased()
    }

    enum CodingKeys: String, CodingKey {
        case id
        case propertyId = "property_id"
        case name
        case exactAddress = "exact_address"
        case zone
        case city
        case state
        case price
        case currency
        case description
        case roomsCount = "rooms_count"
        case status
        case coverPhotoUrl = "cover_photo_url"
        case countryCode = "country_code"
        case latitude
        case longitude
        case userId = "userid"
        case nickname
        case availableSpots = "available_spots"
    }

    public init(
        id: String? = nil,
        propertyId: String? = nil,
        name: String? = nil,
        exactAddress: String? = nil,
        zone: String? = nil,
        city: String? = nil,
        state: String? = nil,
        price: Double? = nil,
        currency: String? = nil,
        description: String? = nil,
        roomsCount: Int? = nil,
        status: ListingStatusEnum? = nil,
        coverPhotoUrl: String? = nil,
        countryCode: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        userId: String? = nil,
        nickname: String? = nil,
        availableSpots: Int? = nil
    ) {
        self.id = id
        self.propertyId = propertyId
        self.name = name
        self.exactAddress = exactAddress
        self.zone = zone
        self.city = city
        self.state = state
        self.price = price
        self.currency = currency
        self.description = description
        self.roomsCount = roomsCount
        self.status = status
        self.coverPhotoUrl = coverPhotoUrl
        self.countryCode = countryCode
        self.latitude = latitude
        self.longitude = longitude
        self.userId = userId
        self.nickname = nickname
        self.availableSpots = availableSpots
    }
    
      
    
}

extension ListingWithProperty{

    var cardItem: ListingCardItem {
        ListingCardItem(
            title: name.orEmpty,
            location: [zone, city]
                .map { $0.orEmpty.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: ", "),
            price: price.orZero.currencyText(currency),
            roommateCount: availableSpots.map(L10n.Listing.availableSpots) ?? "",
            description: description.orEmpty,
            photoUrl: coverPhotoUrl
        )
    }
    
    func getMapPlace() -> PlacePin{
        
        return  PlacePin(
            id: self.id.orEmpty,
            title: self.name.orEmpty,
            coordinate: CLLocationCoordinate2D(latitude: self.latitude ?? 0, longitude: self.longitude ?? 0))
        
        
    }
}
