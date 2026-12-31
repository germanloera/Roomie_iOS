//
//  ExploreTabViewModelTests.swift
//  TrustedRoomieTests
//

import MapKit
import Testing
@testable import TrustedRoomie

@MainActor
final class FakeLocation: LocationRepositoryProtocol {
    struct Failure: Error {}
    var currentLocation: LocationModel?
    var isLoading = false
    var lastError: LocationError?
    /// La posición no llega hasta que la prueba lo ponga en `false`.
    var isWaiting = false
    var result: LocationModel?

    func updateLocation() async throws -> LocationModel {
        while isWaiting { try await Task.sleep(for: .milliseconds(5)) }
        guard let result else { throw Failure() }
        return result
    }
    func getCoordinates(from address: String) async throws -> LocationModel { throw Failure() }
    func startAutoTrackingIfAuthorized() async {}
}

@MainActor
private final class FakePermissions: PermissionManagerProtocol {
    var notificationsStatus: PermissionStatus = .denied
    var locationStatus: PermissionStatus = .authorized
    var requested: [PermissionType] = []
    var openedSettings = false

    func status(for type: PermissionType) -> PermissionStatus { locationStatus }
    func refreshStatuses() async {}
    func requestPermission(_ type: PermissionType) async -> PermissionStatus {
        requested.append(type)
        return locationStatus
    }
    func requestStartupPermissions() async {}
    func openAppSettings() { openedSettings = true }
}

@MainActor
struct ExploreTabViewModelTests {
    private let server = FakeSupabaseRepository()
    private let location = FakeLocation()
    private let permissions = FakePermissions()
    private let user = LocationModel(latitude: 18.51, longitude: -88.30)
    private let room = ListingWithProperty(id: "a", name: "Cuarto", zone: "Centro", city: "Chetumal ", latitude: 18.52, longitude: -88.31)
    private let otherRoom = ListingWithProperty(id: "b", name: "Estudio", zone: "Itzimná", city: "Mérida", latitude: 20.97, longitude: -89.62)
    private let chetumal = Self.city("Chetumal", 55, 18.50, -88.30)
    private let merida = Self.city("Merida", 3, 20.97, -89.62)
    private let mexicoCity = Self.city("Ciudad de México", 12, 19.40, -99.15)

    init() {
        server.cities = [chetumal, merida, mexicoCity]
    }

    private static func city(
        _ name: String, _ count: Int, _ latitude: Double, _ longitude: Double,
        size: Double = 0.06, country: String = "mx"
    ) -> CityPlaces {
        CityPlaces(
            city: name, countryCode: country, listingsCount: count,
            south: latitude - size / 2, north: latitude + size / 2,
            west: longitude - size / 2, east: longitude + size / 2
        )
    }

    /// Con `cameraTimeout` corto, la cámara "se detiene" sola en la región pedida.
    private func makeModel(
        cameraTimeout: Duration = .milliseconds(5),
        locationTimeout: Duration = .seconds(5),
        typingDelay: Duration = .milliseconds(20),
        country: String? = "MX",
        place: CLLocationCoordinate2D? = nil,
        onGeocode: @escaping () -> Void = {}
    ) -> ExploreTabViewModel {
        ExploreTabViewModel(
            locationRepository: location,
            permissionManager: permissions,
            supabaseRepository: server,
            locationTimeout: locationTimeout,
            cameraTimeout: cameraTimeout,
            typingDelay: typingDelay,
            countryCode: country,
            geocode: { _ in
                onGeocode()
                guard let place else { throw FakeLocation.Failure() }
                return place
            }
        )
    }

    private func area(_ latitude: Double, _ longitude: Double, span: Double = 0.05) -> MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )
    }

    /// Sin permiso, con las ciudades a la vista y ninguna búsqueda.
    private func showCities(_ vm: ExploreTabViewModel) async {
        permissions.locationStatus = .denied
        vm.start()
        #expect(await eventually { vm.cities != nil && vm.visibleRegion != nil })
    }

    /// El usuario acerca el mapa a Chetumal y se cargan sus anuncios.
    private func loadChetumal(_ vm: ExploreTabViewModel) async {
        await showCities(vm)
        vm.onCameraSettled(area(18.5, -88.3), byUser: true)
        #expect(await eventually { vm.searchedRegion != nil && !vm.isLoading })
    }

    private func pause(_ milliseconds: Int = 80) async {
        try? await Task.sleep(for: .milliseconds(milliseconds))
    }

    private func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<400 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(5))
        }
        return condition()
    }

    @Test("Los límites salen del centro y la extensión del mapa")
    func bounds() {
        let bounds = MapBounds(region: area(18, -88, span: 2))
        #expect(bounds.south == 17 && bounds.north == 19)
        #expect(bounds.west == -89 && bounds.east == -87)
    }

    @Test("Solo un cambio apreciable cuenta como otra zona")
    func differentArea() {
        let base = area(18.5, -88.3)
        #expect(!ExploreTabViewModel.isDifferentArea(area(18.503, -88.3), from: base))
        #expect(ExploreTabViewModel.isDifferentArea(area(18.52, -88.3), from: base))
        #expect(ExploreTabViewModel.isDifferentArea(area(18.5, -88.3, span: 0.02), from: base))
    }

    @Test("Con permiso centra en el usuario y busca en la zona realmente visible")
    func centersOnUser() async throws {
        location.result = user
        server.onSearch = { _, _ in [room] }
        let vm = makeModel(cameraTimeout: .seconds(30))
        vm.start()
        #expect(await eventually { vm.cameraPosition.region != nil })
        #expect(vm.cameraPosition.region?.center.latitude == user.latitude)
        #expect(server.searches.isEmpty)

        let visible = area(18.51, -88.30, span: 0.12)
        vm.onCameraSettled(visible, byUser: false)
        #expect(await eventually { vm.properties.count == 1 })
        #expect(server.searches == [ListingSearch(bounds: MapBounds(region: visible))])
        #expect(!vm.showsSearchButton)
        #expect(!vm.showsLocationButton)
    }

    @Test("Sin anuncios a 25 km muestra las ciudades de la región sin buscar más")
    func showsRegionCities() async throws {
        location.result = LocationModel(latitude: 18.85, longitude: -88.30)
        server.onSearch = { _, _ in [] }
        server.cities = [Self.city("Chetumal", 55, 18.50, -88.30)]
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsPrompt && vm.showsCities })
        #expect(vm.visibleCities.map(\.city) == ["Chetumal"])
        #expect(server.searches.isEmpty)
        #expect(!vm.showsSearchButton && !vm.showsEmptyMap)
    }

    @Test("Con una ciudad cerca pero sin anuncios visibles amplía una vez, hasta 25 km")
    func widensOnce() async {
        location.result = user
        server.onSearch = { _, _ in [] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsPrompt })
        #expect(server.searches.count == 2)
        let heights = server.searches.compactMap { $0.bounds?.latitudeSpan }
        #expect(heights == heights.sorted() && heights.allSatisfy { $0 < 0.3 })
    }

    @Test("Sin ciudades en la región vuelve a 6 km y avisa, sin pedir anuncios")
    func farFromEverything() async throws {
        location.result = LocationModel(latitude: 23.5, longitude: -92.5)
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsEmptyMessage && vm.searchedRegion != nil })
        #expect(server.searches.isEmpty)
        #expect(try #require(vm.visibleRegion).span.latitudeDelta < 0.06)
        #expect(vm.showsEmptyMap && !vm.showsPrompt)
    }

    @Test("Sin permiso o si falla la ubicación muestra las ciudades y no carga anuncios", arguments: [false, true])
    func citiesWithoutLocation(granted: Bool) async throws {
        permissions.locationStatus = granted ? .authorized : .denied
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsPrompt })
        #expect(server.cityRequests == 1 && server.searches.isEmpty)
        #expect(vm.showsCities && vm.visibleCities.count == 3)
        #expect(vm.showsLocationButton && !vm.showsSearchButton)
        #expect(vm.pins.isEmpty)

        guard !granted else { return }
        vm.enableLocation()
        #expect(permissions.openedSettings)
    }

    @Test("Encuadra las ciudades del país del teléfono; si no hay, todas", arguments: [
        ("MX", ["Chetumal"]), ("FR", ["Chetumal", "Bogotá"]), (nil, ["Chetumal", "Bogotá"])
    ] as [(String?, [String])])
    func phoneRegion(country: String?, expected: [String]) async {
        server.cities = [chetumal, Self.city("Bogotá", 2, 4.7, -74.1, country: "co")]
        let vm = makeModel(country: country)
        await showCities(vm)
        #expect(await eventually { vm.visibleCities.map(\.city) == expected })
        #expect(server.searches.isEmpty)
    }

    @Test("Tocar una ciudad pide sus límites, descarta la vecina y queda por debajo del nivel de estado")
    func selectsCity() async throws {
        server.onSearch = { _, _ in [room, otherRoom] }
        let vm = makeModel()
        await showCities(vm)
        let wide = Self.city("CHETUMAL", 5, 18.5, -88.3, size: 0.95)
        vm.selectCity(wide)
        #expect(await eventually { !vm.isLoading && vm.searchedRegion != nil })
        #expect(server.searches == [ListingSearch(bounds: wide.bounds)])
        #expect(vm.properties.map(\.id) == ["a"])
        #expect(!vm.showsCities && vm.pins.count == 1)
        #expect(!vm.showsSearchButton)
    }

    @Test("Al alejarse a un estado o al país muestra ciudades sin buscar, y al volver los anuncios", arguments: [1.5, 20])
    func zoomsOut(span: Double) async {
        location.result = user
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.properties.count == 1 })
        vm.selectedPlaceID = "a"

        vm.onCameraSettled(area(18.5, -88.3, span: span), byUser: true)
        #expect(vm.showsCities && !vm.visibleCities.isEmpty)
        #expect(!vm.showsSearchButton && vm.selectedListing == nil)
        #expect(vm.filteredProperties.count == 1)

        vm.onCameraSettled(area(18.51, -88.3, span: 0.054), byUser: true)
        #expect(!vm.showsCities && vm.pins.count == 1)
        await pause()
        #expect(server.searches.count == 1)
    }

    @Test("Sin nada cargado busca al llegar a una zona con ciudades, y avisa donde no hay")
    func loadsOnArrival() async {
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        await showCities(vm)
        vm.onCameraSettled(area(25, -95), byUser: true)
        #expect(vm.showsEmptyMessage && vm.showsEmptyMap)
        #expect(server.searches.isEmpty)

        vm.onCameraSettled(area(18.5, -88.3), byUser: true)
        #expect(await eventually { vm.properties.count == 1 })
        #expect(server.searches.count == 1)

        // Con anuncios cargados, la zona vacía se avisa solo en el mapa.
        vm.onCameraSettled(area(25, -95), byUser: true)
        #expect(vm.showsEmptyMap && !vm.showsEmptyMessage)
        #expect(vm.properties.count == 1 && server.searches.count == 1)
    }

    @Test("Une la misma ciudad escrita distinto, pero no otra lejana ni de otro país")
    func mergesCities() {
        let merged = CityPlaces.merged([
            Self.city("ciudad de mexico ", 2, 19.5, -99.2),
            Self.city("Ciudad de México", 10, 19.4, -99.1),
            Self.city("CDMX", 1, 19.4, -99.1),
            Self.city("Ciudad de México", 4, 25, -99.1),
            Self.city("Ciudad de México", 3, 19.4, -99.1, country: "us")
        ])
        #expect(merged.map(\.listingsCount) == [12, 4, 3, 1])
        #expect(merged[0].city == "Ciudad de México")
        #expect(abs(merged[0].north - 19.53) < 0.0001 && abs(merged[0].south - 19.37) < 0.0001)
        #expect(CityPlaces.merged([Self.city(" Chetumal ", 1, 18, -88)])[0].city == "Chetumal")
    }

    @Test("Una ubicación que llega tarde no reemplaza la ciudad elegida")
    func chosenCityWins() async {
        location.result = user
        location.isWaiting = true
        server.onSearch = { _, _ in [otherRoom] }
        let vm = makeModel(locationTimeout: .milliseconds(10))
        vm.start()
        #expect(await eventually { vm.showsPrompt })
        vm.selectCity(merida)
        location.isWaiting = false
        #expect(await eventually { vm.properties.map(\.id) == ["b"] })
        await pause()
        #expect(server.searches == [ListingSearch(bounds: merida.bounds)])
    }

    @Test("Mover el mapa no cancela una búsqueda en camino")
    func movingKeepsSearch() async {
        server.onSearch = { _, _ in
            try? await Task.sleep(for: .milliseconds(60))
            return [room]
        }
        let vm = makeModel()
        await showCities(vm)
        vm.selectCity(chetumal)
        vm.onCameraSettled(area(18.6, -88.4), byUser: true)
        #expect(await eventually { vm.properties.count == 1 })
        #expect(server.searches.count == 1)
    }

    @Test("Los pines en el mismo punto se separan siempre igual y los demás no se mueven")
    func spreadsPins() {
        let stacked = ["c", "a", "b"].map { ListingWithProperty(id: $0, latitude: 18.5, longitude: -88.3) }
        func positions(_ listings: [ListingWithProperty]) -> [String: [Double]] {
            Dictionary(uniqueKeysWithValues: ExploreTabViewModel.spreadPins(listings).map {
                ($0.id, [$0.coordinate.latitude, $0.coordinate.longitude])
            })
        }
        let alone = ListingWithProperty(id: "z", latitude: 18.52, longitude: -88.31)
        let result = positions(stacked + [alone, ListingWithProperty(id: "sin")])
        #expect(Set(result.values).count == 4)
        #expect(result == positions([alone] + stacked.reversed()))
        #expect(result["z"] == [18.52, -88.31])
    }

    @Test("Acomodar el pin elegido no ofrece buscar")
    func selectingPin() async {
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        await loadChetumal(vm)
        vm.selectedPlaceID = "a"
        vm.showSelectedPlace()
        vm.onCameraSettled(area(18.51, -88.31), byUser: false)
        #expect(!vm.showsSearchButton && vm.selectedListing != nil)
        vm.onCameraSettled(area(18.53, -88.31), byUser: true)
        #expect(vm.showsSearchButton)
    }

    // MARK: - Texto

    @Test("Escribir filtra lo cargado por nombre, zona o ciudad, sin pedir nada", arguments: [
        ("CUARTO", 1), ("céntro", 1), (" chetumal ", 1), ("x", 0)
    ])
    func filtersLoaded(text: String, count: Int) async {
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        await loadChetumal(vm)
        vm.filter(text)
        #expect(vm.filteredProperties.count == count)
        #expect(vm.showsNoMatches == (count == 0))
        await pause()
        #expect(server.searches.count == 1)
    }

    @Test("Sin nada cargado el texto busca en todas las zonas tras una pausa, nunca como lugar")
    func searchesWhileTyping() async {
        var geocoded = 0
        server.onSearch = { _, search in search.text == "merida" ? [otherRoom] : [] }
        let vm = makeModel(typingDelay: .milliseconds(100), onGeocode: { geocoded += 1 })
        await showCities(vm)
        vm.filter("m")
        await pause(200)
        #expect(server.searches.isEmpty)

        vm.filter("mer")
        vm.filter("merida")
        #expect(server.searches.isEmpty)
        #expect(await eventually { vm.filteredProperties.map(\.id) == ["b"] })
        #expect(server.searches == [ListingSearch(text: "merida")])

        // Los resultados ya salen de un texto: se vuelve a buscar.
        vm.filter("zzz")
        #expect(await eventually { server.searches.count == 2 && vm.showsNoMatches })
        #expect(!vm.offersSearchEverywhere)
        #expect(geocoded == 0 && vm.placeError == nil)
    }

    @Test("Sin coincidencias en la zona ofrece buscar en todas")
    func searchesEverywhere() async {
        server.onSearch = { _, search in search.text == nil ? [room] : [otherRoom] }
        let vm = makeModel()
        await loadChetumal(vm)
        vm.filter("cuarto")
        vm.submitSearch()
        await pause()
        #expect(server.searches.count == 1)

        vm.filter("Mérida")
        #expect(vm.offersSearchEverywhere)
        vm.submitSearch()
        #expect(await eventually { vm.filteredProperties.map(\.id) == ["b"] })
        #expect(server.searches.last == ListingSearch(text: "Mérida"))
    }

    @Test("Borrar el texto quita sus resultados y vuelve a la zona visible")
    func clearsText() async throws {
        server.onSearch = { _, search in search.text == nil ? [room] : [otherRoom] }
        let vm = makeModel()
        await showCities(vm)
        vm.filter("estudio")
        #expect(await eventually { vm.searchedRegion != nil })
        let visible = MapBounds(region: try #require(vm.visibleRegion))
        vm.filter("")
        #expect(vm.properties.isEmpty)
        #expect(await eventually { vm.properties.map(\.id) == ["a"] })
        #expect(server.searches.last == ListingSearch(bounds: visible))
    }

    @Test("El patrón no deja pasar comodines ni signos del filtro")
    func textPattern() {
        #expect(ListingSearch.accentPattern(" Mérida ") == "%m_r_d_%")
        #expect(ListingSearch.accentPattern("a,b(c)%\".d") == "%__b_c____d%")
        #expect(ListingSearch.accentPattern("Roma 2") == "%r_m_ 2%")
    }

    // MARK: - Errores

    @Test("Si fallan las ciudades avisa y se puede reintentar")
    func citiesFail() async {
        server.cities = nil
        permissions.locationStatus = .denied
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsError })
        #expect(!vm.showsPrompt && !vm.showsEmptyMessage)

        server.cities = [chetumal]
        vm.retry()
        #expect(await eventually { vm.showsPrompt })
        #expect(vm.visibleCities.count == 1 && server.searches.isEmpty)
    }

    @Test("Un fallo de las ciudades no tapa los anuncios ni una búsqueda por texto")
    func citiesFailQuietly() async {
        server.cities = nil
        location.result = user
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.properties.count == 1 && server.cityRequests == 1 })
        #expect(!vm.showsError)

        vm.filter("cuarto")
        vm.searchEverywhere()
        #expect(await eventually { !vm.isSearching })
        #expect(!vm.showsError && vm.filteredProperties.count == 1)
    }

    @Test("Al cambiar un anuncio recarga las ciudades y repite la última búsqueda, si hubo")
    func refreshes() async {
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        await showCities(vm)
        vm.refresh()
        #expect(await eventually { server.cityRequests == 2 })
        #expect(server.searches.isEmpty)
        vm.selectCity(chetumal)
        #expect(await eventually { !vm.isLoading })
        vm.refresh()
        #expect(await eventually { server.searches.count == 2 && server.cityRequests == 3 })
        #expect(server.searches[0] == server.searches[1])
    }

    @Test("Los conteos tienen singular y plural")
    func plurals() {
        func text(_ value: LocalizedStringResource, _ language: String) -> String {
            var value = value
            value.locale = Locale(identifier: language)
            return String(localized: value)
        }
        #expect(text("explore.city_rooms \("Chetumal") \(1)", "en") == "Chetumal, 1 room")
        #expect(text("explore.city_rooms \("Chetumal") \(55)", "es") == "Chetumal, 55 habitaciones")
        #expect(text("explore.rooms_in_area \(1)", "es") == "1 habitación en la zona")
        #expect(text("explore.cities_in_view \(1)", "en") == "1 city with places")
        #expect(text("explore.cities_in_view \(3)", "es") == "3 ciudades con lugares")
    }

    @Test("La tarjeta junta zona y ciudad, sin la que falte")
    func cardLocation() {
        #expect(room.cardItem.location == "Centro, Chetumal")
        #expect(ListingWithProperty(zone: " ", city: "Mérida").cardItem.location == "Mérida")
        #expect(ListingWithProperty(zone: "Centro", description: "Con patio").cardItem.location == "Centro")
        #expect(ListingWithProperty(description: "Con patio").cardItem.description == "Con patio")
    }

    @Test("Al conceder el permiso centra en el usuario")
    func centersWhenGranted() async {
        permissions.locationStatus = .notDetermined
        location.result = user
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsPrompt })
        vm.enableLocation()
        #expect(await eventually { permissions.requested == [.locationWhenInUse] })

        permissions.locationStatus = .authorized
        vm.onLocationStatusChanged()
        #expect(await eventually { server.searches.count == 1 })
        #expect(server.searches[0].bounds != nil)
    }

    @Test("Una posición tardía centra el mapa si nadie lo ha movido", arguments: [false, true])
    func lateLocation(userMoves: Bool) async {
        location.result = user
        location.isWaiting = true
        server.onSearch = { _, _ in [room] }
        let vm = makeModel(locationTimeout: .milliseconds(10))
        vm.start()
        #expect(await eventually { vm.showsPrompt })
        #expect(vm.showsLocationButton)
        if userMoves { vm.onCameraSettled(area(20, -90), byUser: true) }

        location.isWaiting = false
        #expect(await eventually { !vm.showsLocationButton })
        if !userMoves { #expect(await eventually { !server.searches.isEmpty }) }
        await pause()
        #expect(server.searches.count == (userMoves ? 0 : 1))
    }

    @Test("Mover el mapa ofrece buscar, y los anuncios no cambian hasta pedirlo")
    func searchesOnDemand() async {
        server.onSearch = { call, _ in call == 0 ? [room] : [otherRoom] }
        let vm = makeModel()
        await loadChetumal(vm)
        vm.selectedPlaceID = "a"

        let moved = area(20, -90)
        vm.onCameraSettled(moved, byUser: true)
        #expect(vm.showsSearchButton)
        #expect(vm.properties.map(\.id) == ["a"])

        vm.searchVisibleArea()
        #expect(await eventually { vm.properties.map(\.id) == ["b"] })
        #expect(server.searches.last?.bounds == MapBounds(region: moved))
        #expect(!vm.showsSearchButton)
        #expect(vm.selectedPlaceID == nil)
    }

    @Test("Una respuesta vieja no reemplaza a la nueva")
    func ignoresStale() async {
        server.onSearch = { call, _ in
            if call == 0 {
                try? await Task.sleep(for: .milliseconds(100))
                return [room]
            }
            return [otherRoom]
        }
        let vm = makeModel()
        await showCities(vm)
        vm.onCameraSettled(area(18.5, -88.3), byUser: true)
        #expect(await eventually { server.searches.count == 1 })
        vm.onCameraSettled(area(18.5, -88.29), byUser: true)
        vm.searchVisibleArea()
        try? await Task.sleep(for: .milliseconds(200))
        #expect(vm.properties.map(\.id) == ["b"])
    }

    @Test("Un fallo conserva los anuncios y se puede reintentar")
    func keepsResultsOnFailure() async {
        server.onSearch = { call, _ in
            if call == 1 { throw FakeSupabaseRepository.Failure() }
            return call == 0 ? [room] : [otherRoom]
        }
        let vm = makeModel()
        await loadChetumal(vm)
        vm.onCameraSettled(area(20, -90), byUser: true)
        vm.searchVisibleArea()
        #expect(await eventually { vm.searchFailed })
        #expect(vm.properties.map(\.id) == ["a"])

        vm.retry()
        #expect(await eventually { vm.properties.map(\.id) == ["b"] })
        #expect(!vm.searchFailed)
        #expect(server.searches[1] == server.searches[2])
    }

    @Test("Sin anuncios que coincidan, lleva el mapa al lugar escrito y busca en esa zona, sin ampliarla")
    func searchesThePlace() async {
        server.onSearch = { _, _ in [] }
        let vm = makeModel(place: CLLocationCoordinate2D(latitude: 20.97, longitude: -89.62))
        await showCities(vm)
        vm.filter(" Progreso ")
        vm.searchEverywhere()
        #expect(await eventually { vm.showsEmptyMessage })
        #expect(server.searches.count == 2)
        #expect(server.searches[0] == ListingSearch(text: "Progreso"))
        #expect(server.searches[1].text == nil && vm.searchText.isEmpty)
        #expect(abs((vm.searchedRegion?.center.latitude ?? 0) - 20.97) < 0.001)
    }

    @Test("Un lugar que no existe se avisa y conserva la zona")
    func unknownPlace() async {
        server.onSearch = { _, _ in [] }
        let vm = makeModel()
        await showCities(vm)
        let center = vm.visibleRegion?.center.latitude
        vm.filter("  ")
        vm.submitSearch()
        #expect(server.searches.isEmpty)
        vm.filter("xyz")
        vm.submitSearch()
        #expect(await eventually { vm.placeError != nil })
        #expect(server.searches == [ListingSearch(text: "xyz")])
        #expect(vm.visibleRegion?.center.latitude == center && vm.showsNoMatches)
    }
}
