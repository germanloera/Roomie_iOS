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

    // MARK: - Rol

    @Test("El rol sale de la ocupación aunque el perfil no lo traiga")
    func roleFromOccupancy() async {
        #expect(await makeHome().state.isTitular)
        server.occupancy?.role = .tenant
        #expect(await !makeHome().state.isTitular)
    }

    @Test("Sin ocupación, es titular quien tiene anuncio o no es inquilino en su perfil")
    func roleWithoutOccupancy() async {
        server.occupancy = nil
        #expect(await makeHome().state.isTitular)
        #expect(HomeUiState(user: User(role: .leaseholder)).isTitular)
        #expect(!HomeUiState(user: User(role: .tenant)).isTitular)
        // La ocupación manda sobre el perfil.
        #expect(!HomeUiState(user: User(role: .leaseholder), occupancyRole: .tenant).isTitular)
    }

    @Test("La carga guarda a quienes viven en la casa")
    func occupants() async {
        server.members = [HouseOccupant(id: "a"), HouseOccupant(id: "b")]
        #expect(await makeHome().state.occupants.map(\.id) == ["a", "b"])
    }

    // MARK: - Importes

    private static func day(_ offset: Int) -> String {
        Calendar.current.date(byAdding: .day, value: offset, to: .now)!.sqlDay
    }

    private static func timestamp(monthsAgo: Int = 0) -> String {
        Calendar.current.date(byAdding: .month, value: -monthsAgo, to: .now)!
            .formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true))
    }

    private func share(
        _ amount: Double, _ status: PaymentShareStatusEnum, of payment: String = "", by userId: String = "t",
        confirmed: String? = nil
    ) -> SharedPaymentShare {
        SharedPaymentShare(
            sharedPaymentId: payment, userId: userId, amount: amount, status: status, titularConfirmedAt: confirmed
        )
    }

    private func payment(_ id: String, _ offset: Int, total: Double = 100) -> SharedPayment {
        SharedPayment(id: id, name: id, totalAmount: total, dueDate: Self.day(offset))
    }

    /// Los ids van en mayúsculas, como los entrega Auth.
    private func state(
        _ role: OccupantRoleEnum, payments: [SharedPayment] = [], shares: [SharedPaymentShare] = []
    ) -> HomeUiState {
        HomeUiState(
            user: User(id: role == .leaseholder ? "L" : "T"), occupancyRole: role,
            upcomingPayments: payments, shares: shares
        )
    }

    @Test("Los mismos gastos dan a cada rol sus importes, y lo que espera al titular sigue pendiente")
    func amounts() {
        let shares = [
            share(900, .validado, by: "l", confirmed: Self.timestamp()),
            share(700, .pendiente, by: "l"),
            share(100.1, .validado, confirmed: Self.timestamp()),
            share(100.2, .validado, by: "otro", confirmed: Self.timestamp()),
            share(900, .validado, confirmed: Self.timestamp(monthsAgo: 1)),
            share(900, .validado, confirmed: Self.timestamp(monthsAgo: 12)),
            share(900, .validado),
            share(50, .pendiente),
            share(25, .faltaTitular),
            share(24.7, .faltaInquilino, by: "otro")
        ]

        let titular = state(.leaseholder, shares: shares)
        #expect(titular.paid == 200.3 && titular.pending == 99.7)
        // 200.3 de 300 es 66.77 %: se trunca.
        #expect(titular.percent == 66)
        #expect(titular.toConfirm == 1)

        let tenant = state(.tenant, shares: shares)
        #expect(tenant.paid == 100.1 && tenant.pending == 75)
        #expect(tenant.percent == 57)
        #expect(tenant.hasSomethingToPay)
    }

    @Test("Sin gastos todo es cero", arguments: [OccupantRoleEnum.leaseholder, .tenant])
    func noPayments(role: OccupantRoleEnum) {
        let empty = state(role)
        #expect(empty.paid == 0 && empty.pending == 0 && empty.percent == 0 && empty.toConfirm == 0)
        #expect(empty.nextPayment == nil && empty.pendingPayments.isEmpty && !empty.hasSomethingToPay)
    }

    @Test("El inquilino solo ve los pagos donde debe su parte, con su importe; el titular, todos y el total")
    func pendingPayments() {
        let payments = [payment("tarde", 9), payment("mio", 5), payment("listo", 1), payment("ajeno", 3), payment("sin partes", 2)]
        let shares = [
            share(40, .pendiente, of: "mio"),
            share(30, .faltaTitular, of: "tarde"),
            share(50, .validado, of: "listo"),
            share(100, .pendiente, of: "ajeno", by: "otro")
        ]

        let tenant = state(.tenant, payments: payments, shares: shares)
        #expect(tenant.pendingPayments.map(\.id) == ["mio", "tarde"])
        #expect(tenant.pendingPayments.map(tenant.amountToShow) == [40, 30])
        #expect(tenant.nextPayment?.id == "mio")

        let titular = state(.leaseholder, payments: payments, shares: shares)
        #expect(titular.pendingPayments.map(\.id) == ["sin partes", "ajeno", "mio", "tarde"])
        #expect(titular.pendingPayments.allSatisfy { titular.amountToShow($0) == 100 })
    }

    // MARK: - Vencidos

    @Test("Al inquilino le vence lo de ayer sin pagar; lo de hoy y lo ya reportado, no")
    func tenantOverdue() {
        let payments = [payment("ayer", -1), payment("hoy", 0)]
        func tenant(_ status: PaymentShareStatusEnum, by userId: String = "t") -> HomeUiState {
            state(.tenant, payments: payments, shares: payments.map { share(10, status, of: $0.id, by: userId) })
        }

        for unpaid in [PaymentShareStatusEnum.pendiente, .faltaInquilino] {
            #expect(tenant(unpaid).overduePayments.map(\.id) == ["ayer"])
            #expect(tenant(unpaid).nextPayment?.id == "ayer" && tenant(unpaid).hasSomethingToPay)
        }
        let reported = tenant(.faltaTitular)
        #expect(reported.overduePayments.isEmpty && reported.nextPayment == nil && !reported.hasSomethingToPay)
        #expect(reported.pending == 20)
        #expect(tenant(.pendiente, by: "otro").overduePayments.isEmpty)
    }

    @Test("Al titular le vence lo que deben los demás, no su propia parte")
    func titularOverdue() {
        func titular(_ status: PaymentShareStatusEnum, by userId: String) -> [String] {
            state(.leaseholder, payments: [payment("ayer", -1), payment("hoy", 0)], shares: [
                share(10, status, of: "ayer", by: userId), share(10, status, of: "hoy", by: userId)
            ]).overduePayments.map(\.id)
        }
        #expect(titular(.pendiente, by: "t") == ["ayer"])
        #expect(titular(.pendiente, by: "l").isEmpty)
        #expect(titular(.faltaTitular, by: "t").isEmpty)
    }

    @Test("La renta vencida lleva su propio aviso y no se repite en el general")
    func lateRent() {
        var rent = payment("renta", -1)
        rent.rentMonth = "2026-01-01"
        let payments = [rent, payment("gas", -1)]
        func late(_ role: OccupantRoleEnum, _ status: PaymentShareStatusEnum) -> HomeUiState {
            state(role, payments: payments, shares: payments.flatMap { [share(10, status, of: $0.id), share(10, status, of: $0.id, by: "l")] })
        }
        for role in [OccupantRoleEnum.leaseholder, .tenant] {
            let unpaid = late(role, .pendiente)
            #expect(unpaid.lateRents.map(\.share.userId) == ["t"])
            #expect(unpaid.overduePayments.map(\.id) == ["gas"])
            #expect(late(role, .faltaTitular).lateRents.isEmpty)
        }
    }

    // MARK: - Saldos

    @Test("Los saldos suman lo que falta validar y ponen primero lo urgente, sin el titular")
    func balances() {
        var titular = state(.leaseholder, payments: [payment("ayer", -1), payment("hoy", 0)], shares: [
            share(10, .pendiente, of: "ayer", by: "l"),
            share(10, .validado, of: "ayer", by: "listo"),
            share(10, .pendiente, of: "hoy", by: "pendiente"),
            share(10, .faltaTitular, of: "ayer", by: "revision"),
            share(10.1, .pendiente, of: "ayer", by: "vencido"),
            share(10.2, .faltaTitular, of: "hoy", by: "vencido")
        ])
        titular.occupants = ["l", "listo", "pendiente", "revision", "VENCIDO"].map { HouseOccupant(id: $0, userId: $0) }

        let balances = titular.roomieBalances
        #expect(balances.map(\.id) == ["VENCIDO", "revision", "pendiente", "listo"])
        #expect(balances.map(\.status) == [.overdue, .inReview, .pending, .upToDate])
        #expect(balances.map(\.owed) == [20.3, 10, 10, 0])
    }

    // MARK: - Listas

    @Test("Los eventos pasados no salen y los demás van por fecha y hora")
    func events() {
        func event(_ id: String, _ offset: Int, _ time: String = "10:00:00") -> Event {
            Event(id: id, eventDate: Self.day(offset), eventTime: time)
        }
        let state = HomeUiState(upcomingEvents: [
            event("luego", 2), event("ayer", -1), event("hoy tarde", 0, "20:00:00"), event("hoy", 0)
        ])
        #expect(state.nextEvents.map(\.id) == ["hoy", "hoy tarde", "luego"])
    }

    @Test("Primero van las tareas propias, sin cambiar el orden del resto")
    func ownTasksFirst() {
        let state = HomeUiState(user: User(id: "T"), uncompletedTasks: ["x", "t", "y", "t"].enumerated().map {
            HouseTask(id: "\($0.offset)", assignedToUserId: $0.element)
        })
        #expect(state.tasks.map(\.id) == ["1", "3", "0", "2"])
    }

    @Test("Solo salen las invitaciones sin responder y los incidentes abiertos")
    func onlyOpen() async {
        server.invitations = InvitationStatusEnum.allCases.map { Invitation(id: $0.rawValue, status: $0) }
        server.incidents = IncidentStatusEnum.allCases.map { Incident(id: $0.rawValue, status: $0) }
        let state = await makeHome().state
        #expect(state.pendingInvitations.map(\.id) == ["pendiente"])
        #expect(state.openIncidents.map(\.id) == ["abierto"])
    }

    // MARK: - Marcar tareas

    @Test("Una tarea se marca al momento, se queda a la vista y sale en la siguiente recarga")
    func toggleTask() async {
        server.tasks = [HouseTask(id: "a")]
        let vm = await makeHome()
        var doneWhileSaving: [Bool] = []
        server.whileSaving = { doneWhileSaving = vm.state.tasks.map(\.done) }

        await vm.setDone(vm.state.tasks[0], true)
        #expect(doneWhileSaving == [true] && vm.state.tasks.map(\.done) == [true])

        await vm.setDone(vm.state.tasks[0], false)
        #expect(vm.state.tasks.map(\.done) == [false])
        #expect(server.writes == ["done a true", "done a false"])

        await vm.setDone(vm.state.tasks[0], true)
        await vm.refresh()
        #expect(vm.state.tasks.isEmpty)
    }

    @Test("Si no se pudo guardar, la tarea vuelve a pendiente y se avisa")
    func toggleTaskFails() async {
        server.tasks = [HouseTask(id: "a")]
        let vm = await makeHome()
        server.failingWrite = "done"
        await vm.setDone(vm.state.tasks[0], true)
        #expect(vm.state.tasks.map(\.done) == [false])
        #expect(vm.errorMessage != nil)
    }

    @Test("Marcar una tarea durante una recarga no la regresa")
    func toggleTaskWhileReloading() async {
        server.tasks = [HouseTask(id: "a"), HouseTask(id: "b")]
        let vm = await makeHome()

        // La recarga ya leyó la tarea como pendiente cuando se marca.
        var isHeld = true
        server.whileLoadingTasks = { while isHeld { await Task.yield() } }
        let reload = Task { await vm.refresh() }
        #expect(await eventually { vm.isLoading })
        let toggle = Task { await vm.setDone(vm.state.tasks[0], true) }
        #expect(await eventually { server.writes == ["done a true"] })
        #expect(vm.state.tasks.map(\.done) == [true, false])

        isHeld = false
        await reload.value
        await toggle.value
        #expect(vm.state.tasks.map(\.id) == ["b"])
        #expect(!vm.isLoading)
    }

    @Test("Una recarga que termina mientras se guarda no regresa la tarea")
    func reloadEndsWhileSaving() async {
        server.tasks = [HouseTask(id: "a")]
        let vm = await makeHome()
        server.whileSaving = { await vm.refresh() }
        await vm.setDone(vm.state.tasks[0], true)
        #expect(vm.state.tasks.map(\.done) == [true])
    }

    @Test("Otro toque mientras se guarda no manda un segundo cambio")
    func doubleToggle() async {
        server.tasks = [HouseTask(id: "a")]
        let vm = await makeHome()
        server.whileSaving = { await vm.setDone(vm.state.tasks[0], false) }
        await vm.setDone(vm.state.tasks[0], true)
        #expect(server.writes == ["done a true"] && vm.state.tasks.map(\.done) == [true])
    }

    // MARK: - Textos

    @Test("El día y el mes de un evento salen por separado")
    func eventDate() {
        #expect("2027-07-12".sqlDayNumber == "12")
        #expect(!"2027-07-12".sqlShortMonth.contains("12") && "2027-07-12".sqlShortMonth != "2027-07-12")
    }

    @Test("Los textos con valores se resuelven")
    func texts() {
        #expect(L10n.Home.nextPayment("Renta", "5 ene").contains("Renta") && L10n.Home.nextPayment("Renta", "5 ene").contains("5 ene"))
        #expect(L10n.Home.paymentWasDue("Renta", "5 dic").hasPrefix("Renta"))
        #expect(L10n.Home.overduePayments(1) != L10n.Home.overduePayments(2).replacingOccurrences(of: "2", with: "1"))
        #expect(L10n.Home.openIncidents(1) != L10n.Home.openIncidents(2).replacingOccurrences(of: "2", with: "1"))
        #expect(!L10n.Home.owes("$5").contains("home."))
    }
}
