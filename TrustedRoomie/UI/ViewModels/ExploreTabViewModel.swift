//
//  ExploreTabViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import Combine
import Foundation
import MapKit
import SwiftUI

/// Estado de Explorar: cámara del mapa, zona buscada y anuncios encontrados.
///
/// La cámara vive aquí para conservarla al cambiar entre mapa y lista.
@Observable
@MainActor
public final class ExploreTabViewModel: ObservableObject {

    /// Anchos del mapa alrededor del usuario. Se pasa al siguiente si no hay anuncios.
    private static let searchWidths: [CLLocationDistance] = [6_000, 25_000, 100_000]

    /// Qué hacer cuando la cámara termine un movimiento hecho por código.
    private enum CameraGoal {
        case search(level: Int)
        /// Los anuncios ya están cargados; solo falta anotar la zona que cubren.
        case markSearched
    }

    private struct PendingMove {
        let id: UUID
        let region: MKCoordinateRegion
        let goal: CameraGoal
    }

    private enum Request {
        case everywhere
        /// `level` es nil cuando la zona la eligió el usuario: no se amplía.
        case region(MKCoordinateRegion, level: Int?)
    }

    // MARK: - Estado

    public private(set) var properties: [ListingWithProperty] = []
    public private(set) var isLoading = false
    public private(set) var searchFailed = false
    var activeView: ExplorerView = .map
    var cameraPosition: MapCameraPosition = .automatic
    var selectedPlaceID: String?
    var searchText = ""
    var placeError: String?
    private(set) var visibleRegion: MKCoordinateRegion?
    private(set) var searchedRegion: MKCoordinateRegion?

    private var hasSearched = false
    private var userMovedMap = false
    private var locationFailed = false
    private var pendingMove: PendingMove?

    // MARK: - Dependencias

    private let location: any LocationRepositoryProtocol
    private let permissions: any PermissionManagerProtocol
    private let repository: any SupabaseRepositoryProtocol
    private let locationTimeout: Duration
    private let cameraTimeout: Duration
    private let geocode: (String) async throws -> CLLocationCoordinate2D

    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var searchID = UUID()
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var locateTask: Task<Void, Never>?
    @ObservationIgnored private var placeTask: Task<Void, Never>?

    public init(
        locationRepository: (any LocationRepositoryProtocol)? = nil,
        permissionManager: (any PermissionManagerProtocol)? = nil,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        locationTimeout: Duration = .seconds(8),
        cameraTimeout: Duration = .seconds(2),
        geocode: @escaping (String) async throws -> CLLocationCoordinate2D = { try await ListingViewModel.searchCoordinates(address: $0) }
    ) {
        location = locationRepository ?? LocationRepository.shared
        permissions = permissionManager ?? PermissionManager.shared
        repository = supabaseRepository
        self.locationTimeout = locationTimeout
        self.cameraTimeout = cameraTimeout
        self.geocode = geocode
    }

    // MARK: - Lo que muestra la pantalla

    var locationStatus: PermissionStatus { permissions.locationStatus }

    var showsLocationButton: Bool { !locationStatus.isAuthorized || locationFailed }

    var showsSearchButton: Bool {
        guard pendingMove == nil, !isLoading, let visibleRegion else { return false }
        guard let searchedRegion else { return userMovedMap }
        return Self.isDifferentArea(visibleRegion, from: searchedRegion)
    }

    var showsEmptyMessage: Bool {
        hasSearched && properties.isEmpty && !isLoading && !searchFailed && pendingMove == nil
    }

    var selectedListing: ListingWithProperty? {
        guard let selectedPlaceID else { return nil }
        return properties.first { $0.id == selectedPlaceID }
    }

    // MARK: - Acciones

    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        if locationStatus.isAuthorized {
            locateUser()
        } else {
            search(.everywhere)
        }
    }

    func onLocationStatusChanged() {
        guard hasStarted, locationStatus.isAuthorized else { return }
        locateUser()
    }

    func enableLocation() {
        userMovedMap = false
        if locationStatus.isAuthorized {
            locateUser()
        } else if locationStatus.canRequestDirectly {
            // Al concederse llega por `onLocationStatusChanged`.
            Task { _ = await permissions.requestPermission(.locationWhenInUse) }
        } else {
            permissions.openAppSettings()
        }
    }

    func searchVisibleArea() {
        guard let visibleRegion else { return }
        search(.region(visibleRegion, level: nil))
    }

    /// Lleva el mapa al lugar escrito y busca ahí.
    func searchPlace() {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        placeTask?.cancel()
        placeTask = Task {
            do {
                let place = try await geocode(text)
                guard !Task.isCancelled else { return }
                // El usuario eligió la zona: ni su ubicación ni la ampliación automática la cambian.
                locateTask?.cancel()
                userMovedMap = true
                cancelSearch()
                moveCamera(to: Self.region(around: place, level: 1), goal: .search(level: 1))
            } catch {
                guard !Task.isCancelled else { return }
                e("ExploreTabViewModel -> searchPlace", error: error)
                placeError = L10n.string("explore.place_not_found")
            }
        }
    }

    func retry() {
        search(lastRequest)
    }

    /// Repite la última búsqueda si ya hubo una.
    func refresh() {
        guard hasSearched else { return }
        retry()
    }

    func onCameraSettled(_ region: MKCoordinateRegion, byUser: Bool) {
        visibleRegion = region
        if byUser { userMovedMap = true }
        guard let move = pendingMove else { return }

        if byUser {
            // El usuario se adelantó: se respeta su zona y no se vuelve a mover el mapa.
            pendingMove = nil
            if case .search = move.goal { search(.region(region, level: nil)) }
        } else if !Self.isDifferentCenter(region, from: move.region) {
            finish(move, at: region)
        }
    }

    func setTab(_ view: ExplorerView) {
        // Una posición elegida con gestos no se restaura sola al volver a crear el mapa.
        if view == .map, let visibleRegion, pendingMove == nil {
            cameraPosition = .region(visibleRegion)
        }
        activeView = view
    }

    /// Anuncio con ese id, para abrir su detalle desde el mapa o la lista.
    func listing(id: String) -> ListingWithProperty {
        properties.first { $0.id == id } ?? ListingWithProperty(id: id)
    }

    // MARK: - Ubicación

    private func locateUser() {
        locateTask?.cancel()
        locationFailed = false
        locateTask = Task {
            if let current = location.currentLocation {
                center(on: current)
                return
            }

            let request = Task { try await location.updateLocation() }
            do {
                let current = try await withTimeout(locationTimeout) { try await request.value }
                center(on: current)
            } catch {
                guard !Task.isCancelled else { return }
                locationFailed = true
                if !hasSearched { search(.everywhere) }

                // Tras agotar el tiempo, la posición aún puede llegar.
                guard error is TimeoutError,
                      let late = try? await request.value,
                      !Task.isCancelled else { return }
                locationFailed = false
                center(on: late)
            }
        }
    }

    private func center(on location: LocationModel) {
        guard !Task.isCancelled, !userMovedMap else { return }
        // Los resultados en camino son de otra zona.
        cancelSearch()
        userCoordinate = location.coordinate
        moveCamera(to: Self.region(around: location.coordinate, level: 0), goal: .search(level: 0))
    }

    @ObservationIgnored private var userCoordinate: CLLocationCoordinate2D?

    // MARK: - Cámara

    private func moveCamera(to region: MKCoordinateRegion, goal: CameraGoal) {
        let move = PendingMove(id: UUID(), region: region, goal: goal)
        pendingMove = move
        withAnimation(.easeInOut) { cameraPosition = .region(region) }

        // El mapa no avisa si ya estaba ahí o si se está viendo la lista.
        Task {
            try? await Task.sleep(for: cameraTimeout)
            guard pendingMove?.id == move.id else { return }
            finish(move, at: region)
        }
    }

    private func finish(_ move: PendingMove, at region: MKCoordinateRegion) {
        pendingMove = nil
        visibleRegion = region
        switch move.goal {
        case .search(let level):
            search(.region(region, level: level))
        case .markSearched:
            searchedRegion = region
        }
    }

    // MARK: - Búsqueda

    @ObservationIgnored private var lastRequest: Request = .everywhere

    private func cancelSearch() {
        searchTask?.cancel()
        searchID = UUID()
        isLoading = false
    }

    private func search(_ request: Request) {
        cancelSearch()
        let id = searchID
        lastRequest = request
        isLoading = true
        searchFailed = false

        var search = ListingSearch()
        if case .region(let region, _) = request { search.bounds = MapBounds(region: region) }

        searchTask = Task {
            do {
                let found = try await repository.getNearbyProperties(search)
                guard id == searchID else { return }
                isLoading = false
                show(found, for: request)
            } catch {
                guard id == searchID else { return }
                isLoading = false
                searchFailed = true
                e("getNearbyProperties", error: error)
            }
        }
    }

    private func show(_ found: [ListingWithProperty], for request: Request) {
        hasSearched = true
        properties = found
        if selectedListing == nil { selectedPlaceID = nil }

        switch request {
        case .everywhere:
            searchedRegion = nil
            guard !userMovedMap, pendingMove == nil, let region = Self.region(fitting: found) else { return }
            moveCamera(to: region, goal: .markSearched)

        case .region(let region, let level):
            searchedRegion = region
            guard found.isEmpty, !userMovedMap, let level, let userCoordinate else { return }
            if level + 1 < Self.searchWidths.count {
                moveCamera(to: Self.region(around: userCoordinate, level: level + 1), goal: .search(level: level + 1))
            } else {
                moveCamera(to: Self.region(around: userCoordinate, level: 0), goal: .markSearched)
            }
        }
    }

    // MARK: - Geometría

    private static func region(around center: CLLocationCoordinate2D, level: Int) -> MKCoordinateRegion {
        let width = searchWidths[level]
        return MKCoordinateRegion(center: center, latitudinalMeters: width, longitudinalMeters: width)
    }

    /// Región que contiene todos los anuncios, con margen para que los pines no toquen el borde.
    static func region(fitting listings: [ListingWithProperty]) -> MKCoordinateRegion? {
        let latitudes = listings.compactMap(\.latitude)
        let longitudes = listings.compactMap(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max(),
              let west = longitudes.min(), let east = longitudes.max() else { return nil }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: min(max((north - south) * 1.3, 0.02), 170),
                longitudeDelta: min(max((east - west) * 1.3, 0.02), 350)
            )
        )
    }

    /// Ignora los movimientos pequeños para no ofrecer una búsqueda que daría lo mismo.
    static func isDifferentArea(_ region: MKCoordinateRegion, from other: MKCoordinateRegion) -> Bool {
        let zoom = region.span.latitudeDelta / max(other.span.latitudeDelta, .ulpOfOne)
        return isDifferentCenter(region, from: other) || zoom < 0.75 || zoom > 1.33
    }

    private static func isDifferentCenter(_ region: MKCoordinateRegion, from other: MKCoordinateRegion) -> Bool {
        abs(region.center.latitude - other.center.latitude) > other.span.latitudeDelta * 0.15
            || abs(region.center.longitude - other.center.longitude) > other.span.longitudeDelta * 0.15
    }
}
