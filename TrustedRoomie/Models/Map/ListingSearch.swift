//
//  ListingSearch.swift
//  TrustedRoomie
//

import Foundation
import MapKit

/// Rectángulo geográfico que delimita una búsqueda.
nonisolated public struct MapBounds: Hashable, Sendable {
    public var south: Double
    public var north: Double
    public var west: Double
    public var east: Double

    /// Más que esto en el lado corto ya es un estado: supera a una ciudad con sus alrededores.
    private static let stateLevelMeters = 60_000.0
    private static let metersPerDegree = 111_320.0

    public init(south: Double, north: Double, west: Double, east: Double) {
        self.south = south
        self.north = north
        self.west = west
        self.east = east
    }

    public init(region: MKCoordinateRegion) {
        south = max(region.center.latitude - region.span.latitudeDelta / 2, -90)
        north = min(region.center.latitude + region.span.latitudeDelta / 2, 90)
        west = max(region.center.longitude - region.span.longitudeDelta / 2, -180)
        east = min(region.center.longitude + region.span.longitudeDelta / 2, 180)
    }

    var latitudeSpan: Double { north - south }
    var longitudeSpan: Double { east - west }

    /// Se ve un estado o más.
    var isStateLevel: Bool {
        let shrink = cos((south + north) / 2 * .pi / 180)
        return min(latitudeSpan, longitudeSpan * shrink) * Self.metersPerDegree > Self.stateLevelMeters
    }

    func overlaps(_ other: MapBounds) -> Bool {
        south <= other.north && north >= other.south && west <= other.east && east >= other.west
    }

    func union(_ other: MapBounds) -> MapBounds {
        MapBounds(
            south: min(south, other.south), north: max(north, other.north),
            west: min(west, other.west), east: max(east, other.east)
        )
    }

    /// Región que contiene los límites, ampliados por `margin` y con lados dentro de `span`, en grados.
    func region(span: ClosedRange<Double>, margin: Double = 1.3) -> MKCoordinateRegion {
        func side(_ length: Double) -> Double { min(max(length * margin, span.lowerBound), span.upperBound) }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: min(side(latitudeSpan), 170),
                longitudeDelta: side(longitudeSpan)
            )
        )
    }
}

/// Ciudad con anuncios disponibles y los límites que ocupan.
nonisolated public struct CityPlaces: Decodable, Equatable, Sendable {
    /// Lados en grados al encuadrar una ciudad. El máximo queda por debajo del nivel de estado.
    static let citySpan = 0.02...0.45
    /// Lados en grados al encuadrar varias, con sitio a los lados para sus nombres.
    static let overviewSpan = 5.0...350.0
    static let overviewMargin = 1.8
    /// Dos ciudades con el mismo nombre y más separadas que esto, en grados, son distintas.
    private static let sameCitySpan = 1.0

    public var city: String
    public var countryCode: String
    public var listingsCount: Int
    public var south: Double
    public var north: Double
    public var west: Double
    public var east: Double

    enum CodingKeys: String, CodingKey {
        case city
        case countryCode = "country_code"
        case listingsCount = "listings_count"
        case south, north, west, east
    }

    var bounds: MapBounds { MapBounds(south: south, north: north, west: west, east: east) }

    var center: CLLocationCoordinate2D { bounds.region(span: Self.citySpan).center }

    func isNamed(_ name: String?) -> Bool { (name ?? "").searchable == city.searchable }

    private func isSame(as other: CityPlaces) -> Bool {
        let both = bounds.union(other.bounds)
        return isNamed(other.city) && countryCode == other.countryCode
            && both.latitudeSpan < Self.sameCitySpan && both.longitudeSpan < Self.sameCitySpan
    }

    /// Une la misma ciudad escrita de varias formas: cada titular escribe la suya. Conserva el nombre más usado.
    static func merged(_ cities: [CityPlaces]) -> [CityPlaces] {
        cities.sorted { $0.listingsCount > $1.listingsCount }.reduce(into: []) { result, city in
            if let index = result.firstIndex(where: { $0.isSame(as: city) }) {
                let both = result[index].bounds.union(city.bounds)
                result[index].listingsCount += city.listingsCount
                (result[index].south, result[index].north) = (both.south, both.north)
                (result[index].west, result[index].east) = (both.west, both.east)
            } else {
                var city = city
                city.city = city.city.trimmingCharacters(in: .whitespacesAndNewlines)
                result.append(city)
            }
        }
    }
}

/// Criterios de búsqueda de anuncios. Los filtros futuros se agregan aquí.
nonisolated public struct ListingSearch: Equatable, Sendable {
    public var bounds: MapBounds?
    /// Texto en el título, la zona o la ciudad.
    public var text: String?

    public init(bounds: MapBounds? = nil, text: String? = nil) {
        self.bounds = bounds
        self.text = text
    }

    /// Patrón para ilike que no distingue acentos: solo compara consonantes y dígitos; el resto vale
    /// cualquier letra. Así el texto tampoco puede alterar el filtro. Quien busca afina después el resultado.
    // shortcut: trae anuncios de más y el tope podría dejar fuera alguno; usar unaccent en el servidor si pasa.
    static func accentPattern(_ text: String) -> String {
        let kept = "bcdfghjklmpqrstvwxyz0123456789 "
        let letters = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return "%" + String(letters.map { kept.contains($0) ? $0 : "_" }) + "%"
    }
}
