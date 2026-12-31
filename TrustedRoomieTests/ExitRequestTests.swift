//
//  ExitRequestTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct ExitRequestTests {
    private let server = FakeSupabaseRepository()
    private let auth = FakeAuthRepository()
    private let today = "2027-01-15"

    /// "t" es el inquilino que sale; "l", el titular; "x", otro inquilino.
    private func makeRoomies(_ user: String) async -> RoomiesViewModel {
        let isTitular = user == "l"
        server.occupancy = occupant(user)
        auth.current = .authenticated(userId: user.uppercased(), email: nil, userData: User(id: user))
        let session = UserSessionManager(authRepository: FakeAuthRepository(), supabaseRepository: server)
        session.updateLocalUser(User(id: user, role: isTitular ? .leaseholder : .tenant, createdAt: "2026-12-01T00:00:00+00:00"))
        let vm = RoomiesViewModel(supabaseRepository: server, authRepository: auth, sessionManager: session)
        #expect(await eventually { vm.hasLoadedOccupancy && !vm.isLoading })
        vm.errorMessage = nil
        return vm
    }

    private func occupant(_ user: String, status: OccupantStatusEnum = .activo) -> HouseOccupant {
        HouseOccupant(id: "o-\(user)", propertyId: "p", userId: user, role: user == "l" ? .leaseholder : .tenant, status: status)
    }

    private func request(
        _ by: ExitInitiatorEnum, _ status: ExitRequestStatusEnum = .pendiente, date: String? = nil
    ) -> ExitRequest {
        ExitRequest(id: "e", propertyId: "p", tenantUserId: "t", initiatedBy: by, reason: "Trabajo", proposedDate: date, status: status)
    }

    // MARK: - Quién ve cada acción

    @Test("Quien inicia cancela y la otra parte responde")
    func pendingActions() async {
        let tenant = await makeRoomies("t"), titular = await makeRoomies("l"), other = await makeRoomies("x")

        let byTenant = request(.inquilino)
        #expect(tenant.exitActions(for: byTenant, today: today) == [.cancel])
        #expect(titular.exitActions(for: byTenant, today: today) == [.accept, .reject])
        #expect(other.exitActions(for: byTenant, today: today) == [])

        let byTitular = request(.titular, date: "2027-01-20")
        #expect(titular.exitActions(for: byTitular, today: today) == [.cancel])
        #expect(tenant.exitActions(for: byTitular, today: today) == [.accept, .reject])
        // Versión anterior: el titular la inició sin fecha
        #expect(tenant.exitActions(for: request(.titular), today: today) == [.reject])
    }

    @Test("La salida acordada se confirma desde su fecha, por cualquiera de los dos", arguments: ["t", "l"])
    func agreedActions(user: String) async {
        let vm = await makeRoomies(user)
        for by in ExitInitiatorEnum.allCases {
            #expect(vm.exitActions(for: request(by, .acordada, date: "2027-01-16"), today: today) == [])
            #expect(vm.exitActions(for: request(by, .acordada, date: "2027-01-15"), today: today) == [.complete])
            #expect(vm.exitActions(for: request(by, .acordada, date: "2026-12-31"), today: today) == [.complete])
            #expect(vm.exitActions(for: request(by, .cancelada, date: "2027-01-01"), today: today) == [])
        }
    }

    @Test("Solo se inicia una salida si no hay otra abierta")
    func canStart() async {
        // Quedó en salida propuesta sin solicitud: puede volver a pedirla
        let leaving = occupant("t", status: .salidaPropuesta)
        let tenant = await makeRoomies("t"), titular = await makeRoomies("l")
        #expect(tenant.canRequestOwnExit(leaving) && !tenant.canRequestOwnExit(occupant("x")))
        #expect(titular.canProposeExit(leaving) && !titular.canProposeExit(occupant("l")))
        #expect(!tenant.canProposeExit(occupant("x")))

        // A medias: hay solicitud, pero la ocupación siguió activa
        server.exitRequests = [request(.inquilino)]
        await titular.refresh()
        #expect(!titular.canProposeExit(occupant("t")) && titular.canProposeExit(occupant("x")))
        #expect(await !makeRoomies("t").canRequestOwnExit(occupant("t")))
    }

    // MARK: - Pedir

    @Test("Solo el titular envía la fecha, con el día de su zona horaria", arguments: [("t", "null"), ("l", "2099-03-09")])
    func requests(user: String, date: String) async throws {
        let vm = await makeRoomies(user)
        vm.selectRoomie(occupant("t"))
        #expect(!vm.canSubmitLeave)
        vm.leaveReason = .trabajo
        // Las 23:30 de aquí pueden ser ya el día siguiente en GMT.
        vm.leaveDate = try #require(Calendar.current.date(from: DateComponents(year: 2099, month: 3, day: 9, hour: 23, minute: 30)))
        #expect(await vm.submitLeave())
        #expect(server.writes == ["request o-t Trabajo \(date)"])
    }

    @Test("El titular tiene que elegir la fecha, desde hoy; el inquilino no")
    func leaveDate() async {
        let titular = await makeRoomies("l")
        titular.selectRoomie(occupant("t"))
        titular.leaveReason = .trabajo
        #expect(titular.leaveDate == nil && !titular.canSubmitLeave)
        titular.leaveDate = .now.addingTimeInterval(-86_400 * 2)
        #expect(!titular.canSubmitLeave)
        #expect(await !titular.submitLeave())
        titular.leaveDate = .now
        #expect(titular.canSubmitLeave)
        titular.selectRoomie(occupant("x"))
        #expect(titular.leaveDate == nil)

        let tenant = await makeRoomies("t")
        tenant.selectRoomie(occupant("t"))
        tenant.leaveReason = .trabajo
        #expect(await tenant.submitLeave())
        #expect(server.writes == ["request o-t Trabajo null"])
    }

    @Test("Hoy es el día local, también a las 23:30")
    func localDay() throws {
        let late = try #require(Calendar.current.date(from: DateComponents(year: 2027, month: 1, day: 5, hour: 23, minute: 30)))
        #expect(late.sqlDay == "2027-01-05")
    }

    // MARK: - Responder y finalizar

    @Test("El titular acepta con fecha; rechazar y cancelar no la envían")
    func responds() async {
        let titular = await makeRoomies("l")
        // Sin fecha, o con una que ya pasó, no llega al servidor
        await titular.perform(.accept, on: request(.inquilino), date: nil)
        await titular.perform(.accept, on: request(.inquilino), date: .now.addingTimeInterval(-86_400 * 2))
        await titular.perform(.accept, on: request(.inquilino), date: .now)
        await titular.perform(.reject, on: request(.inquilino), date: nil)

        let tenant = await makeRoomies("t")
        await tenant.perform(.cancel, on: request(.inquilino), date: nil)
        await tenant.perform(.accept, on: request(.titular, date: "2027-01-20"), date: nil)
        // No le corresponde: no llega al servidor
        await tenant.perform(.accept, on: request(.inquilino), date: nil)
        #expect(server.writes == ["respond e true \(Date.now.sqlDay)", "respond e false null", "respond e false null", "respond e true null"])
    }

    @Test("Al finalizar, el inquilino vuelve a leer su rol aunque se pierda la respuesta", arguments: [false, true])
    func completes(isAnswerLost: Bool) async {
        let vm = await makeRoomies("t")
        server.onExitSaved = { [server] in server.occupancy = nil }
        server.exitError = isAnswerLost ? URLError(.timedOut) : nil
        await vm.perform(.complete, on: request(.inquilino, .acordada, date: "2026-12-01"), date: nil)
        #expect(server.writes == ["complete e"])
        #expect(vm.occupancy == nil)
        #expect(auth.refreshes == 1)
        #expect((vm.errorMessage != nil) == isAnswerLost)
    }

    @Test("Si confirmó el titular, el inquilino se actualiza al recargar y el titular conserva su rol")
    func completedByTitular() async {
        let titular = await makeRoomies("l")
        await titular.perform(.complete, on: request(.inquilino, .acordada, date: "2026-12-01"), date: nil)
        #expect(auth.refreshes == 0)

        let tenant = await makeRoomies("t")
        server.occupancy = nil
        await tenant.refresh()
        #expect(auth.refreshes == 1)
    }

    // MARK: - Errores

    @Test("Cada error tiene su texto y la tab se recarga", arguments: ExitError.allCases)
    func errors(error: ExitError) async {
        let vm = await makeRoomies("l")
        server.exitError = error
        server.exitRequests = [request(.inquilino)]
        await vm.perform(.reject, on: request(.inquilino), date: nil)
        #expect(vm.errorMessage == error.errorDescription)
        #expect(vm.errorMessage?.contains("roomies.exit_error") == false)
        #expect(vm.exitRequests.count == 1)
        #expect(!vm.isSubmitting)

        vm.selectRoomie(occupant("x"))
        vm.leaveReason = .otro
        vm.leaveDate = .now
        #expect(await !vm.submitLeave())
        #expect(vm.formErrorMessage == error.errorDescription)
    }

    @Test("Un fallo de red lleva el texto general")
    func networkError() async {
        let vm = await makeRoomies("l")
        server.exitError = URLError(.notConnectedToInternet)
        await vm.perform(.reject, on: request(.inquilino), date: nil)
        #expect(vm.errorMessage == ExitError.generic.errorDescription)
    }
}
