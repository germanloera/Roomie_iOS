//
//  RoomiesTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct RoomiesTests {
    private let server = FakeSupabaseRepository()
    private let auth = FakeAuthRepository()

    /// El servidor entrega las invitaciones de la más reciente a la más antigua.
    init() {
        server.propertySummary = PropertySummary(id: "p", name: "Casa Roma", zone: nil, city: "CDMX")
        server.propertyInvitations = [
            Invitation(id: "aceptada", status: .aceptada),
            Invitation(id: "pendiente-2", status: .pendiente),
            Invitation(id: "rechazada", status: .rechazada),
            Invitation(id: "pendiente-1", status: .pendiente)
        ]
    }

    private var invitationCalls: [String] { server.calls.filter { $0.hasPrefix("propertyInvitations") } }

    private func signIn(_ user: String, _ role: OccupantRoleEnum) {
        server.occupancy = HouseOccupant(id: "o-\(user)", propertyId: "p", userId: user, role: role)
        auth.send(.authenticated(userId: user.uppercased(), email: nil, userData: User(id: user)))
    }

    private func makeRoomies(_ role: OccupantRoleEnum = .leaseholder) async -> RoomiesViewModel {
        signIn("u", role)
        let session = UserSessionManager(authRepository: FakeAuthRepository(), supabaseRepository: server)
        let vm = RoomiesViewModel(supabaseRepository: server, authRepository: auth, sessionManager: session)
        #expect(await eventually { (vm.hasLoadedOccupancy || vm.loadFailed) && !vm.isLoading })
        return vm
    }

    // MARK: - Invitaciones

    @Test("El titular ve los tres estados: primero las pendientes, y cada grupo por fecha")
    func allInvitations() async {
        let vm = await makeRoomies()
        #expect(vm.invitations?.map(\.id) == ["pendiente-2", "pendiente-1", "aceptada", "rechazada"])
        #expect(vm.pendingInvitationsCount == 2)
        #expect(invitationCalls == ["propertyInvitations p"])
        #expect(!vm.loadFailed)
    }

    @Test("El inquilino no consulta invitaciones")
    func tenant() async {
        let vm = await makeRoomies(.tenant)
        #expect(vm.invitations == nil && !vm.loadFailed)
        #expect(invitationCalls.isEmpty)
    }

    @Test("Al cambiar de usuario no quedan las invitaciones del anterior")
    func userChange() async {
        let vm = await makeRoomies()
        #expect(vm.invitations != nil)
        // Otro titular de la misma casa: solo se vacían si se borran al cambiar de sesión.
        server.propertyInvitationsError = URLError(.notConnectedToInternet)
        signIn("v", .leaseholder)
        #expect(await eventually { vm.loadFailed && !vm.isLoading })
        #expect(vm.occupancy?.userId == "v" && vm.invitations == nil)
    }

    @Test("Antes de salir se suma lo que la persona no ha avisado")
    func exitDebt() async {
        func share(_ user: String, _ status: PaymentShareStatusEnum, _ amount: Double) -> SharedPaymentShare {
            SharedPaymentShare(userId: user, amount: amount, status: status)
        }
        server.shares = [
            share("t", .pendiente, 100.1), share("t", .faltaInquilino, 50), share("t", .faltaTitular, 7),
            share("t", .validado, 9), share("x", .pendiente, 30)
        ]
        let vm = await makeRoomies()
        #expect(vm.debt(for: ExitRequest(id: "e", propertyId: "p", tenantUserId: "T")) == 150.1)
        #expect(vm.debt(for: ExitRequest(id: "e", propertyId: "p", tenantUserId: "z")) == 0)
    }

    // MARK: - Errores

    @Test("Si no se pueden leer, hay error de carga sin alerta, y reintentar lo quita")
    func firstLoadFails() async {
        server.propertyInvitationsError = URLError(.notConnectedToInternet)
        let vm = await makeRoomies()
        #expect(vm.loadFailed && vm.invitations == nil && vm.errorMessage == nil)
        #expect(vm.property != nil)

        server.propertyInvitationsError = nil
        await vm.refresh()
        #expect(!vm.loadFailed && vm.invitations?.count == 4)
    }

    @Test("Si falla una recarga, lo anterior sigue a la vista", arguments: ["invitations", "occupancy"])
    func reloadFails(read: String) async {
        let vm = await makeRoomies()
        if read == "occupancy" {
            server.homeErrors["occupancy"] = URLError(.timedOut)
        } else {
            server.propertyInvitationsError = URLError(.timedOut)
        }
        await vm.refresh()
        #expect(vm.loadFailed && vm.invitations?.count == 4 && vm.property != nil)
    }

    @Test("Una acción de salida que falla muestra su alerta, no el aviso de carga")
    func actionFails() async {
        let vm = await makeRoomies()
        let request = ExitRequest(id: "e", propertyId: "p", tenantUserId: "t")
        server.exitRequests = [request]
        server.exitError = ExitError.notAllowed
        await vm.perform(.reject, on: request, date: nil)
        #expect(vm.errorMessage == ExitError.notAllowed.errorDescription)
        #expect(!vm.loadFailed)

        // Una recarga no cierra la alerta.
        await vm.refresh()
        #expect(vm.errorMessage != nil)
    }
}
