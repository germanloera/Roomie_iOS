//
//  HomeTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct HomeTests {
    private let server = FakeSupabaseRepository()
    private let auth = FakeAuthRepository()

    /// Titular que vive en "casa" y después publicó "otra".
    init() {
        server.occupancy = HouseOccupant(id: "o", propertyId: "casa", userId: "user-1", role: .leaseholder)
        server.listingRow = Listing(id: "anuncio-casa", propertyId: "casa", currency: "USD")
        server.currentListing = Listing(id: "anuncio-otra", propertyId: "otra", currency: "MXN")
        server.payments = [SharedPayment(id: "g", name: "Gas", totalAmount: 100, dueDate: "2027-01-10")]
        auth.current = session("USER-1")
    }

    private func session(_ id: String) -> UserSession {
        .authenticated(userId: id, email: nil, userData: User(id: id.lowercased()))
    }

    /// Espera a que termine la primera carga, con éxito o no.
    private func makeHome() async -> HomeViewModel {
        let vm = HomeViewModel(supabaseRepository: server, authRepository: auth)
        vm.startObservingSession()
        #expect(await eventually { (vm.hasLoaded || vm.loadFailed) && !vm.isLoading })
        return vm
    }

    // MARK: - Casa

    @Test("Con dos propiedades, Inicio muestra la casa donde vive y las invitaciones de su anuncio")
    func twoProperties() async {
        let vm = await makeHome()
        #expect(vm.state.listing?.id == "anuncio-casa" && vm.state.listing?.currency == "USD")
        #expect(server.calls.filter { $0.hasPrefix("payments") } == ["payments casa"])
        #expect(server.calls.filter { $0.hasPrefix("invitations") } == ["invitations anuncio-casa"])
    }

    @Test("Sin anuncio de su casa, el titular la sigue viendo y no se piden invitaciones")
    func deletedListing() async {
        server.listingRow = nil
        let vm = await makeHome()
        #expect(vm.state.listing == nil && !vm.loadFailed)
        #expect(server.calls.contains("payments casa"))
        #expect(!server.calls.contains { $0.hasPrefix("invitations") })
    }

    @Test("El inquilino no tiene anuncio, aunque su casa sí")
    func tenant() async {
        server.occupancy?.role = .tenant
        server.currentListing = nil
        let vm = await makeHome()
        #expect(vm.state.listing == nil)
        #expect(server.calls.contains("payments casa"))
        #expect(!server.calls.contains { $0.hasPrefix("invitations") })
    }

    @Test("Con anuncio pero sin ocupación se muestra la casa del anuncio")
    func listingWithoutOccupancy() async {
        server.occupancy = nil
        let vm = await makeHome()
        #expect(vm.state.listing?.id == "anuncio-otra")
        #expect(server.calls.contains("payments otra") && server.calls.contains("invitations anuncio-otra"))
    }

    // MARK: - Fallos de carga

    @Test("Si falla la primera carga hay error, y reintentar lo quita", arguments: ["occupancy", "incidents"])
    func firstLoadFails(read: String) async {
        server.homeErrors[read] = URLError(.notConnectedToInternet)
        let vm = await makeHome()
        #expect(vm.loadFailed && !vm.hasLoaded)

        server.homeErrors = [:]
        await vm.refresh()
        #expect(!vm.loadFailed && vm.hasLoaded)
        #expect(vm.state.upcomingPayments.count == 1)
    }

    @Test("Si falla una recarga se avisa y no se mezcla lo anterior con lo nuevo")
    func reloadFails() async {
        let vm = await makeHome()
        server.occupancy?.propertyId = "nueva"
        server.listingRow = Listing(id: "anuncio-nuevo", propertyId: "nueva")
        server.payments = []
        server.homeErrors["incidents"] = URLError(.notConnectedToInternet)
        await vm.refresh()
        #expect(vm.loadFailed && vm.hasLoaded && !vm.isLoading)
        #expect(vm.state.listing?.id == "anuncio-casa" && vm.state.upcomingPayments.count == 1)
    }

    @Test("Una carga cancelada no es un error", arguments: [CancellationError(), URLError(.cancelled)] as [any Error])
    func cancelled(error: any Error) async {
        let vm = await makeHome()
        server.homeErrors["occupancy"] = error
        await vm.refresh()
        #expect(!vm.loadFailed && vm.hasLoaded && !vm.isLoading)
        #expect(vm.state.upcomingPayments.count == 1)
    }

    @Test("Al cerrar sesión se limpia el error")
    func signOut() async {
        server.homeErrors["occupancy"] = URLError(.notConnectedToInternet)
        let vm = await makeHome()
        #expect(vm.loadFailed)
        vm.errorMessage = "error"
        auth.send(.guest)
        #expect(await eventually { !vm.loadFailed && vm.errorMessage == nil })
        #expect(!vm.hasLoaded)
    }

    @Test("Al cambiar de usuario se limpia el error")
    func userChange() async {
        server.homeErrors["occupancy"] = URLError(.notConnectedToInternet)
        let vm = await makeHome()
        #expect(vm.loadFailed)
        // La carga del nuevo usuario se cancela, así que no es ella la que quita el error.
        server.homeErrors["occupancy"] = CancellationError()
        auth.send(session("USER-2"))
        #expect(await eventually { vm.state.user?.id == "user-2" && !vm.isLoading })
        #expect(!vm.loadFailed)
    }
}
