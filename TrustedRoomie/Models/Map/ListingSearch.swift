//
//  ListingSearch.swift
//  TrustedRoomie
//

import Foundation
import MapKit

/// Rectángulo geográfico que delimita una búsqueda.
nonisolated public struct MapBounds: Equatable, Sendable {
    public var south: Double
    public var north: Double
    public var west: Double
    public var east: Double

    public init(region: MKCoordinateRegion) {
        south = max(region.center.latitude - region.span.latitudeDelta / 2, -90)
        north = min(region.center.latitude + region.span.latitudeDelta / 2, 90)
        west = max(region.center.longitude - region.span.longitudeDelta / 2, -180)
        east = min(region.center.longitude + region.span.longitudeDelta / 2, 180)
    }
}

/// Criterios de búsqueda de anuncios. Los filtros futuros se agregan aquí.
nonisolated public struct ListingSearch: Equatable, Sendable {
    /// `nil` busca en todas las zonas.
    public var bounds: MapBounds?

    public init(bounds: MapBounds? = nil) {
        self.bounds = bounds
    }
}
