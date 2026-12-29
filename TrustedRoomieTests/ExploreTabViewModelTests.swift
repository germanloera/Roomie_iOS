//
//  ExploreTabViewModelTests.swift
//  TrustedRoomieTests
//

import MapKit
import Testing
@testable import TrustedRoomie

@MainActor
private final class FakeLocation: LocationRepositoryProtocol {
    struct Failure: Error {}
    var currentLocation: LocationModel?
    var isLoading = false
    var lastError: LocationError?
    var delay: Duration = .zero
    var result: LocationModel?

    func updateLocation() async throws -> LocationModel {
        try await Task.sleep(for: delay)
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
    var photoLibraryStatus: PermissionStatus = .denied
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
    private let room = ListingWithProperty(id: "a", latitude: 18.52, longitude: -88.31)
    private let otherRoom = ListingWithProperty(id: "b", latitude: 18.50, longitude: -88.29)

    /// Con `cameraTimeout` corto, la cámara "se detiene" sola en la región pedida.
    private func makeModel(
        cameraTimeout: Duration = .milliseconds(5),
        locationTimeout: Duration = .seconds(5),
        place: CLLocationCoordinate2D? = nil
    ) -> ExploreTabViewModel {
        ExploreTabViewModel(
            locationRepository: location,
            permissionManager: permissions,
            supabaseRepository: server,
            locationTimeout: locationTimeout,
            cameraTimeout: cameraTimeout,
            geocode: { _ in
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

    @Test("Sin anuncios cerca amplía dos veces y vuelve al acercamiento inicial")
    func widens() async throws {
        location.result = user
        server.onSearch = { _, _ in [] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.showsEmptyMessage })
        #expect(server.searches.count == 3)
        let heights = server.searches.compactMap { $0.bounds.map { $0.north - $0.south } }
        #expect(heights == heights.sorted())
        #expect(MapBounds(region: try #require(vm.visibleRegion)) == server.searches[0].bounds)
    }

    @Test("Sin permiso busca en todas partes, encuadra los anuncios y ofrece activar la ubicación")
    func fitsWithoutPermission() async throws {
        permissions.locationStatus = .denied
        server.onSearch = { _, _ in [room, otherRoom] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.searchedRegion != nil })
        #expect(server.searches == [ListingSearch()])
        let bounds = MapBounds(region: try #require(vm.visibleRegion))
        #expect(bounds.south < 18.50 && bounds.north > 18.52)
        #expect(vm.showsLocationButton)

        vm.enableLocation()
        #expect(permissions.openedSettings)
    }

    @Test("Al conceder el permiso centra en el usuario")
    func centersWhenGranted() async {
        permissions.locationStatus = .notDetermined
        location.result = user
        server.onSearch = { _, _ in [room] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.searchedRegion != nil })
        vm.enableLocation()
        #expect(await eventually { permissions.requested == [.locationWhenInUse] })

        permissions.locationStatus = .authorized
        vm.onLocationStatusChanged()
        #expect(await eventually { server.searches.count == 2 })
        #expect(server.searches[1].bounds != nil)
    }

    @Test("Una posición tardía centra el mapa si nadie lo ha movido", arguments: [false, true])
    func lateLocation(userMoves: Bool) async {
        location.result = user
        location.delay = .seconds(1) // Más que la pausa del hilo principal al arrancar la suite.
        server.onSearch = { _, _ in [room] }
        let vm = makeModel(locationTimeout: .milliseconds(10))
        vm.start()
        #expect(await eventually { vm.searchedRegion != nil })
        #expect(vm.showsLocationButton)
        if userMoves { vm.onCameraSettled(area(20, -90), byUser: true) }

        #expect(await eventually { !vm.showsLocationButton })
        try? await Task.sleep(for: .milliseconds(50))
        #expect(server.searches.count == (userMoves ? 1 : 2))
    }

    @Test("Mover el mapa ofrece buscar, y los anuncios no cambian hasta pedirlo")
    func searchesOnDemand() async {
        permissions.locationStatus = .denied
        server.onSearch = { call, _ in call == 0 ? [room] : [otherRoom] }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.searchedRegion != nil })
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
        permissions.locationStatus = .denied
        server.onSearch = { call, _ in
            if call == 0 {
                try? await Task.sleep(for: .milliseconds(100))
                return [room]
            }
            return [otherRoom]
        }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { server.searches.count == 1 })
        vm.onCameraSettled(area(18.5, -88.29), byUser: true)
        vm.searchVisibleArea()
        try? await Task.sleep(for: .milliseconds(200))
        #expect(vm.properties.map(\.id) == ["b"])
    }

    @Test("Un fallo conserva los anuncios y se puede reintentar")
    func keepsResultsOnFailure() async {
        permissions.locationStatus = .denied
        server.onSearch = { call, _ in
            if call == 1 { throw FakeSupabaseRepository.Failure() }
            return call == 0 ? [room] : [otherRoom]
        }
        let vm = makeModel()
        vm.start()
        #expect(await eventually { vm.searchedRegion != nil })
        vm.onCameraSettled(area(20, -90), byUser: true)
        vm.searchVisibleArea()
        #expect(await eventually { vm.searchFailed })
        #expect(vm.properties.map(\.id) == ["a"])

        vm.retry()
        #expect(await eventually { vm.properties.map(\.id) == ["b"] })
        #expect(!vm.searchFailed)
        #expect(server.searches[1] == server.searches[2])
    }

    @Test("Buscar un lugar lleva ahí el mapa y busca en esa zona, sin ampliarla")
    func searchesThePlace() async {
        server.onSearch = { _, _ in [] }
        let vm = makeModel(place: CLLocationCoordinate2D(latitude: 20.97, longitude: -89.62))
        vm.searchText = " Mérida "
        vm.searchPlace()
        #expect(await eventually { vm.showsEmptyMessage })
        #expect(server.searches.count == 1)
        #expect(abs((vm.searchedRegion?.center.latitude ?? 0) - 20.97) < 0.001)
    }

    @Test("Un lugar que no existe se avisa y conserva la zona")
    func unknownPlace() async {
        let vm = makeModel()
        vm.searchText = "  "
        vm.searchPlace()
        vm.searchText = "xyz"
        vm.searchPlace()
        #expect(await eventually { vm.placeError != nil })
        #expect(server.searches.isEmpty)
    }
}
