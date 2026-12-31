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
    private static let searchWidths: [CLLocationDistance] = [6_000, 25_000]
    /// Más lejos ya es un estado: se muestran sus ciudades en vez de buscar.
    private static let regionWidth: CLLocationDistance = 100_000
    private static let minimumText = 2
    /// Unos 40 metros, en grados.
    private static let pinSpread = 0.00036

    /// Qué hacer cuando la cámara termine un movimiento hecho por código.
    private enum CameraGoal {
        /// `level` es nil cuando la zona la eligió el usuario: no se amplía.
        case search(level: Int?)
        /// Los anuncios ya están cargados; solo falta anotar la zona que cubren.
        case markSearched
        case showOnly
    }

    private struct PendingMove {
        let id: UUID
        let region: MKCoordinateRegion
        let goal: CameraGoal
    }

    private enum Request {
        case city(CityPlaces)
        /// `findsPlace`: sin resultados, busca el texto como un lugar del mapa.
        case text(String, findsPlace: Bool)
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
    /// Texto del buscador. Filtra los anuncios ya cargados.
    private(set) var searchText = ""
    var placeError: String?
    private(set) var visibleRegion: MKCoordinateRegion?
    private(set) var searchedRegion: MKCoordinateRegion?

    /// Ciudades con anuncios disponibles; nil hasta que cargan.
    private(set) var cities: [CityPlaces]?
    private var citiesLoading = false
    private var citiesFailed = false
    /// Los anuncios cargados salen de buscar un texto en todas las zonas.
    private var isTextSearch = false
    /// Ya se lanzó alguna búsqueda o se mostraron las ciudades.
    private var hasRequested = false
    /// Ya respondió alguna búsqueda.
    private var hasResults = false
    /// El mapa se movió para acomodar el pin elegido: no es otra zona.
    private var shiftedByPin = false
    private var userMovedMap = false
    private var locationFailed = false
    private var pendingMove: PendingMove?

    // MARK: - Dependencias

    private let location: any LocationRepositoryProtocol
    private let permissions: any PermissionManagerProtocol
    private let repository: any SupabaseRepositoryProtocol
    private let locationTimeout: Duration
    private let cameraTimeout: Duration
    private let typingDelay: Duration
    private let countryCode: String?
    private let geocode: (String) async throws -> CLLocationCoordinate2D

    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var searchID = UUID()
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var locateTask: Task<Void, Never>?
    @ObservationIgnored private var citiesTask: Task<Void, Never>?
    @ObservationIgnored private var typingTask: Task<Void, Never>?
    /// Falta encuadrar las ciudades: se hace cuando lleguen.
    @ObservationIgnored private var framesCities = false
    /// Posición exacta del mapa, para restaurarla al volver de la lista. Nil si el mapa aún no la mostró.
    @ObservationIgnored private var camera: MapCamera?
    /// Lo último que se buscó; nil si solo se han mostrado las ciudades.
    @ObservationIgnored private var lastRequest: Request?
    @ObservationIgnored private var userCoordinate: CLLocationCoordinate2D?

    public init(
        locationRepository: (any LocationRepositoryProtocol)? = nil,
        permissionManager: (any PermissionManagerProtocol)? = nil,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        locationTimeout: Duration = .seconds(8),
        cameraTimeout: Duration = .seconds(2),
        typingDelay: Duration = .milliseconds(400),
        countryCode: String? = Locale.current.region?.identifier,
        geocode: @escaping (String) async throws -> CLLocationCoordinate2D = { try await ListingViewModel.searchCoordinates(address: $0) }
    ) {
        location = locationRepository ?? LocationRepository.shared
        permissions = permissionManager ?? PermissionManager.shared
        repository = supabaseRepository
        self.locationTimeout = locationTimeout
        self.cameraTimeout = cameraTimeout
        self.typingDelay = typingDelay
        self.countryCode = countryCode
        self.geocode = geocode
    }

    // MARK: - Lo que muestra la pantalla

    var locationStatus: PermissionStatus { permissions.locationStatus }

    var showsLocationButton: Bool { !locationStatus.isAuthorized || locationFailed }

    /// Anuncios cuyo título, zona o ciudad contienen el texto escrito.
    var filteredProperties: [ListingWithProperty] { properties.filter(matchesText) }

    private func matchesText(_ listing: ListingWithProperty) -> Bool {
        let text = searchText.searchable
        return text.isEmpty
            || [listing.name, listing.zone, listing.city].contains { $0.orEmpty.searchable.contains(text) }
    }

    /// Anuncios visibles en el mapa con la posición de su pin.
    var pins: [PlacePin] {
        let shown = Set(filteredProperties.map(\.id))
        // Se reparten antes de filtrar para que un pin no cambie de sitio al escribir.
        return Self.spreadPins(properties).filter { shown.contains($0.id) }
    }

    var isSearching: Bool {
        if case .search = pendingMove?.goal { return true }
        return isLoading || !hasRequested || (citiesLoading && cities == nil && properties.isEmpty)
    }

    /// De un estado en adelante el mapa muestra ciudades en vez de anuncios.
    var showsCities: Bool {
        visibleRegion.map { MapBounds(region: $0).isStateLevel } ?? properties.isEmpty
    }

    var visibleCities: [CityPlaces] {
        guard let visibleRegion else { return cities ?? [] }
        let bounds = MapBounds(region: visibleRegion)
        return (cities ?? []).filter { $0.bounds.overlaps(bounds) }
    }

    var showsSearchButton: Bool {
        guard pendingMove == nil, !isSearching, !showsCities, !shiftedByPin, let visibleRegion else { return false }
        guard let searchedRegion else { return userMovedMap }
        return Self.isDifferentArea(visibleRegion, from: searchedRegion)
    }

    /// Que falten las ciudades solo importa si no hay anuncios que mostrar.
    var showsError: Bool {
        guard !isSearching else { return false }
        return searchFailed || (citiesFailed && cities == nil && !isTextSearch && (showsCities || !hasResults))
    }

    /// No hay anuncios en la zona visible.
    var showsEmptyMessage: Bool {
        guard !isSearching, !showsError, !isTextSearch, pendingMove == nil, properties.isEmpty else { return false }
        return showsCities ? visibleCities.isEmpty : hasResults
    }

    /// Ningún anuncio cargado coincide con el texto, o ninguno en todas las zonas.
    var showsNoMatches: Bool {
        guard !isSearching, !searchFailed, !properties.isEmpty || (isTextSearch && hasResults) else { return false }
        return filteredProperties.isEmpty
    }

    /// El mapa muestra una zona sin lugares, aunque la lista conserve los de otra.
    var showsEmptyMap: Bool {
        guard !showsEmptyMessage else { return true }
        return !isSearching && !showsError && !showsNoMatches && pendingMove == nil
            && cities != nil && visibleCities.isEmpty
    }

    var offersSearchEverywhere: Bool { showsNoMatches && !isTextSearch && canSearchText }

    private var trimmedText: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSearchText: Bool { trimmedText.count >= Self.minimumText }

    /// Aún no hay una zona elegida: la lista pide escribir una.
    var showsPrompt: Bool {
        properties.isEmpty && !isSearching && !showsError && !showsEmptyMessage && !showsNoMatches
    }

    var selectedListing: ListingWithProperty? {
        guard let selectedPlaceID, !showsCities else { return nil }
        return filteredProperties.first { $0.id == selectedPlaceID }
    }

    // MARK: - Acciones

    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        loadCities()
        if locationStatus.isAuthorized {
            locateUser()
        } else {
            showCities()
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

    /// Filtra los anuncios cargados. Si no hay, o si vienen de otro texto, busca en todas las zonas.
    func filter(_ text: String) {
        guard text != searchText else { return }
        searchText = text
        typingTask?.cancel()
        if trimmedText.isEmpty {
            if isTextSearch { leaveTextSearch() }
        } else if isTextSearch || properties.isEmpty {
            typingTask = Task {
                try? await Task.sleep(for: typingDelay)
                guard !Task.isCancelled else { return }
                searchEveryArea(findsPlace: false)
            }
        }
    }

    /// Tecla Buscar del teclado: solo busca más si lo cargado no coincide.
    func submitSearch() {
        if filteredProperties.isEmpty { searchEverywhere() }
    }

    /// Busca el texto en todas las zonas y, si no hay anuncios, como un lugar del mapa.
    func searchEverywhere() {
        searchEveryArea(findsPlace: true)
    }

    private func searchEveryArea(findsPlace: Bool) {
        typingTask?.cancel()
        guard canSearchText else { return }
        stopLocating()
        search(.text(trimmedText, findsPlace: findsPlace))
    }

    /// Lleva el mapa a la ciudad y carga solo sus anuncios.
    func selectCity(_ city: CityPlaces) {
        typingTask?.cancel()
        stopLocating()
        searchText = ""
        selectedPlaceID = nil
        search(.city(city))
        moveCamera(to: city.bounds.region(span: CityPlaces.citySpan), goal: .markSearched)
    }

    /// Sube el pin seleccionado para que la tarjeta no lo tape.
    func showSelectedPlace() {
        guard selectedListing != nil, let pin = pins.first(where: { $0.id == selectedPlaceID }) else { return }
        shiftedByPin = !showsSearchButton
        let span = visibleRegion?.span ?? MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        let center = CLLocationCoordinate2D(
            latitude: pin.coordinate.latitude - span.latitudeDelta * 0.15,
            longitude: pin.coordinate.longitude
        )
        setCamera(.region(MKCoordinateRegion(center: center, span: span)))
    }

    /// Repite lo que haya fallado.
    func retry() {
        if citiesFailed { loadCities() }
        if searchFailed, let lastRequest { search(lastRequest) }
    }

    /// Vuelve a pedir las ciudades y repite la última búsqueda, si ya hubo una.
    func refresh() {
        guard hasStarted else { return }
        loadCities()
        switch lastRequest {
        case .text(let text, _): search(.text(text, findsPlace: false))
        case let request?: search(request)
        case nil: break
        }
    }

    /// `byUser`: con un gesto o con el botón de ubicación.
    func onCameraSettled(_ region: MKCoordinateRegion, camera: MapCamera? = nil, byUser: Bool) {
        visibleRegion = region
        self.camera = camera
        let move = pendingMove

        if byUser {
            // El usuario se adelantó: se respeta su zona y no se vuelve a mover el mapa.
            userMovedMap = true
            shiftedByPin = false
            pendingMove = nil
            var searches = hasStarted && !isLoading && properties.isEmpty && !isTextSearch
            if case .search = move?.goal { searches = true }
            if searches { searchArea(region, level: nil) }
        } else if let move, Self.isFramed(move.region, by: region) {
            finish(move, at: region)
        }
    }

    func setTab(_ view: ExplorerView) {
        // Una posición elegida con gestos no se restaura sola al volver a crear el mapa.
        if view == .map, pendingMove == nil {
            if let camera {
                cameraPosition = .camera(camera)
            } else if let visibleRegion {
                // El mapa aún no la mostró: lo que se verá depende de su tamaño.
                moveCamera(to: visibleRegion, goal: searchedRegion == nil ? .showOnly : .markSearched)
            }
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
                if !hasRequested { showCities() }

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
        framesCities = false
        if isTextSearch { searchText = "" }
        userCoordinate = location.coordinate
        moveCamera(to: Self.region(around: location.coordinate, width: Self.searchWidths[0]), goal: .search(level: 0))
    }

    /// El usuario eligió qué ver: la ubicación que llegue después ya no mueve el mapa.
    private func stopLocating() {
        locateTask?.cancel()
        framesCities = false
        userMovedMap = true
        pendingMove = nil
    }

    // MARK: - Ciudades

    private func loadCities() {
        citiesTask?.cancel()
        citiesLoading = true
        citiesFailed = false
        citiesTask = Task {
            do {
                let found = try await repository.getAvailableCities()
                guard !Task.isCancelled else { return }
                cities = CityPlaces.merged(found)
                citiesLoading = false
                if framesCities { frameCities() }
            } catch {
                guard !Task.isCancelled else { return }
                citiesLoading = false
                citiesFailed = true
                e("getAvailableCities", error: error)
            }
        }
    }

    /// Sin ubicación no se carga ningún anuncio: se muestran las ciudades que tienen.
    private func showCities() {
        framesCities = true
        hasRequested = true
        if cities != nil { frameCities() }
    }

    private func frameCities() {
        framesCities = false
        guard !userMovedMap, let cities else { return }
        let here = cities.filter { $0.countryCode.lowercased() == countryCode?.lowercased() }
        let bounds = (here.isEmpty ? cities : here).map(\.bounds)
        guard let first = bounds.first else { return }
        let region = bounds.dropFirst().reduce(first) { $0.union($1) }
            .region(span: CityPlaces.overviewSpan, margin: CityPlaces.overviewMargin)
        moveCamera(to: region, goal: .showOnly)
    }

    // MARK: - Cámara

    private func setCamera(_ position: MapCameraPosition) {
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .easeInOut) { cameraPosition = position }
    }

    private func moveCamera(to region: MKCoordinateRegion, goal: CameraGoal) {
        let move = PendingMove(id: UUID(), region: region, goal: goal)
        pendingMove = move
        shiftedByPin = false
        camera = nil
        setCamera(.region(region))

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
            searchArea(region, level: level)
        case .markSearched:
            searchedRegion = region
        case .showOnly:
            break
        }
    }

    // MARK: - Búsqueda

    private func cancelSearch() {
        searchTask?.cancel()
        searchID = UUID()
        isLoading = false
    }

    /// Busca en la zona sin que el usuario lo pida: nunca en un estado entero ni donde no hay ciudades.
    private func searchArea(_ region: MKCoordinateRegion, level: Int?) {
        let bounds = MapBounds(region: region)
        let hasCities = cities?.contains { $0.bounds.overlaps(bounds) } ?? true
        if hasCities, !bounds.isStateLevel {
            search(.region(region, level: level))
            return
        }
        cancelSearch()
        hasRequested = true
        searchFailed = false
        isTextSearch = false
        if !bounds.isStateLevel {
            lastRequest = .region(region, level: level)
            show([], for: .region(region, level: level))
        }
    }

    /// Se borró el texto: sus resultados ya no aplican y vuelve lo que haya en la zona visible.
    private func leaveTextSearch() {
        cancelSearch()
        clearResults()
        if let visibleRegion { searchArea(visibleRegion, level: nil) }
    }

    private func clearResults() {
        lastRequest = nil
        properties = []
        selectedPlaceID = nil
        isTextSearch = false
        hasResults = false
        searchFailed = false
        searchedRegion = nil
    }

    private func search(_ request: Request) {
        cancelSearch()
        let id = searchID
        lastRequest = request
        isLoading = true
        searchFailed = false
        hasRequested = true
        if case .text = request { isTextSearch = true } else { isTextSearch = false }

        searchTask = Task {
            do {
                let found = try await listings(for: request)
                if found.isEmpty, case .region(_, _?) = request {
                    // Al terminar de ampliar hay que saber si la región tiene ciudades.
                    await citiesTask?.value
                }
                guard id == searchID else { return }
                if case .text(let text, findsPlace: true) = request, !found.contains(where: matchesText) {
                    await searchPlace(text, id: id)
                    return
                }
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

    private func listings(for request: Request) async throws -> [ListingWithProperty] {
        switch request {
        case .region(let region, _):
            return try await repository.getNearbyProperties(ListingSearch(bounds: MapBounds(region: region)))
        case .text(let text, _):
            return try await repository.getNearbyProperties(ListingSearch(text: text))
        case .city(let city):
            // Dentro de los límites de una ciudad puede haber anuncios de la vecina.
            return try await repository.getNearbyProperties(ListingSearch(bounds: city.bounds))
                .filter { city.isNamed($0.city) }
        }
    }

    /// Lleva el mapa al lugar escrito y busca ahí.
    private func searchPlace(_ text: String, id: UUID) async {
        let place = try? await geocode(text)
        guard id == searchID else { return }
        isLoading = false
        // Si el usuario siguió escribiendo, ese lugar ya no es el que busca.
        guard let place, text == trimmedText else {
            show([], for: .text(text, findsPlace: true))
            if text == trimmedText { placeError = L10n.string("explore.place_not_found") }
            return
        }
        clearResults()
        // El texto ya cumplió: dejarlo ocultaría los anuncios de la zona.
        searchText = ""
        moveCamera(to: Self.region(around: place, width: Self.searchWidths[1]), goal: .search(level: nil))
    }

    private func show(_ found: [ListingWithProperty], for request: Request) {
        hasResults = true
        properties = found
        if !found.contains(where: { $0.id == selectedPlaceID }) { selectedPlaceID = nil }

        switch request {
        case .city:
            // La zona se anota cuando llega la cámara.
            break

        case .text:
            guard let region = Self.region(fitting: filteredProperties) else { return }
            moveCamera(to: region, goal: .markSearched)

        case .region(let region, let level):
            searchedRegion = region
            guard found.isEmpty, !userMovedMap, let level, let userCoordinate else { return }
            if level + 1 < Self.searchWidths.count {
                let wider = Self.region(around: userCoordinate, width: Self.searchWidths[level + 1])
                moveCamera(to: wider, goal: .search(level: level + 1))
                return
            }
            let wider = Self.region(around: userCoordinate, width: Self.regionWidth)
            let bounds = MapBounds(region: wider)
            if cities?.contains(where: { $0.bounds.overlaps(bounds) }) == true {
                moveCamera(to: wider, goal: .showOnly)
            } else {
                moveCamera(to: Self.region(around: userCoordinate, width: Self.searchWidths[0]), goal: .markSearched)
            }
        }
    }

    // MARK: - Geometría

    private static func region(around center: CLLocationCoordinate2D, width: CLLocationDistance) -> MKCoordinateRegion {
        MKCoordinateRegion(center: center, latitudinalMeters: width, longitudinalMeters: width)
    }

    /// Región que contiene todos los anuncios, con margen para que los pines no toquen el borde.
    static func region(fitting listings: [ListingWithProperty]) -> MKCoordinateRegion? {
        let latitudes = listings.compactMap(\.latitude)
        let longitudes = listings.compactMap(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max(),
              let west = longitudes.min(), let east = longitudes.max() else { return nil }
        return MapBounds(south: south, north: north, west: west, east: east).region(span: 0.02...350)
    }

    /// El servidor redondea las coordenadas: los anuncios que caen en el mismo punto se reparten en un
    /// círculo, siempre en el mismo orden, para poder tocarlos todos.
    static func spreadPins(_ listings: [ListingWithProperty]) -> [PlacePin] {
        let pins = listings.filter { $0.latitude != nil && $0.longitude != nil }.map { $0.getMapPlace() }
        let points = Dictionary(grouping: pins) { [$0.coordinate.latitude, $0.coordinate.longitude] }
        return points.values.flatMap { stacked -> [PlacePin] in
            guard stacked.count > 1 else { return stacked }
            return stacked.sorted { $0.id < $1.id }.enumerated().map { index, pin in
                let angle = 2 * Double.pi * Double(index) / Double(stacked.count)
                return PlacePin(id: pin.id, title: pin.title, coordinate: CLLocationCoordinate2D(
                    latitude: pin.coordinate.latitude + pinSpread * sin(angle),
                    longitude: pin.coordinate.longitude + pinSpread * cos(angle)
                ))
            }
        }
    }

    /// Ignora los movimientos pequeños para no ofrecer una búsqueda que daría lo mismo.
    static func isDifferentArea(_ region: MKCoordinateRegion, from other: MKCoordinateRegion) -> Bool {
        let zoom = region.span.latitudeDelta / max(other.span.latitudeDelta, .ulpOfOne)
        return isDifferentCenter(region, from: other) || zoom < 0.75 || zoom > 1.33
    }

    /// El mapa que muestra `visible` ya llegó a `region`. Tolera lo que MapKit añade alrededor.
    private static func isFramed(_ region: MKCoordinateRegion, by visible: MKCoordinateRegion) -> Bool {
        let fill = max(
            region.span.latitudeDelta / max(visible.span.latitudeDelta, .ulpOfOne),
            region.span.longitudeDelta / max(visible.span.longitudeDelta, .ulpOfOne)
        )
        return !isDifferentCenter(visible, from: region) && (0.4...1.33).contains(fill)
    }

    private static func isDifferentCenter(_ region: MKCoordinateRegion, from other: MKCoordinateRegion) -> Bool {
        abs(region.center.latitude - other.center.latitude) > other.span.latitudeDelta * 0.15
            || abs(region.center.longitude - other.center.longitude) > other.span.longitudeDelta * 0.15
    }
}
