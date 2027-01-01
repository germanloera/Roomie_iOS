//
//  InvitationTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct InvitationTests {
    private let server = FakeSupabaseRepository()
    private let auth = FakeAuthRepository()

    // MARK: - Enviar

    private func makeForm() -> SendInviteViewModel {
        let form = SendInviteViewModel(chatId: "c", listingPrice: 6500, supabaseRepository: server)
        form.deposit = "0"
        form.moveInDate = .now
        return form
    }

    @Test("Envía los acuerdos con el día elegido en la zona del usuario")
    func sends() async throws {
        let form = makeForm()
        // Las 23:30 de aquí pueden ser ya el día siguiente en GMT.
        form.moveInDate = try #require(Calendar.current.date(from: DateComponents(year: 2099, month: 3, day: 9, hour: 23, minute: 30)))
        form.welcomeMessage = "  Hola  "

        #expect(await form.send())
        #expect(server.sentInvitation == NewInvitation(
            chatId: "c", moveInDate: "2099-03-09", welcomeMessage: "Hola",
            monthlyPrice: 6500, deposit: 0, minimumStayMonths: 6, paymentDueDay: 5
        ))
    }

    @Test("No se envía si falta un dato o no es válido")
    func validates() {
        #expect(SendInviteViewModel(chatId: "c", listingPrice: 6500, supabaseRepository: server).moveInDate == nil)
        #expect(makeForm().canSend)
        let changes: [(SendInviteViewModel) -> Void] = [
            { $0.moveInDate = nil }, { $0.moveInDate = .now.addingTimeInterval(-86_400 * 2) },
            { $0.deposit = "" }, { $0.monthlyPrice = "" }, { $0.monthlyPrice = "0" }, { $0.monthlyPrice = "10000000000" },
            { $0.minimumStayMonths = "0" }, { $0.minimumStayMonths = "61" },
            { $0.paymentDueDay = "0" }, { $0.paymentDueDay = "29" },
            { $0.welcomeMessage = String(repeating: "a", count: 1001) }
        ]
        for change in changes {
            let form = makeForm()
            change(form)
            #expect(!form.canSend)
        }
    }

    @Test("Con renta de la casa propone la parte igual y su día, y no envía hasta saberlo")
    func houseRent() async {
        let form = SendInviteViewModel(chatId: "c", listingPrice: 6500, propertyId: "p", supabaseRepository: server)
        form.deposit = "0"
        form.moveInDate = .now
        server.canReadRent = false
        await form.loadHouseRent()
        #expect(form.loadFailed && !form.canSend)

        server.canReadRent = true
        server.rent = HouseRent(propertyId: "p", total: 9000, dueDay: 12, firstMonth: "2026-01-01")
        server.equalShare = 2250.5
        await form.loadHouseRent()
        #expect(!form.loadFailed && form.canSend)
        #expect(form.monthlyPrice == "2250.5" && form.paymentDueDay == "12")
    }

    @Test("Sin renta de la casa, la invitación queda como estaba")
    func noHouseRent() async {
        let form = SendInviteViewModel(chatId: "c", listingPrice: 6500, propertyId: "p", supabaseRepository: server)
        await form.loadHouseRent()
        #expect(form.houseRent == nil && !form.needsHouseRent)
        #expect(form.monthlyPrice == "6500" && form.paymentDueDay == "5")
    }

    @Test("Cada motivo de rechazo tiene su texto", arguments: InvitationError.allCases)
    func rejection(error: InvitationError) async {
        server.invitationError = error
        let form = makeForm()
        #expect(await !form.send())
        #expect(form.errorMessage == error.errorDescription)
        #expect(form.errorMessage?.contains("invitation.error") == false)
    }

    // MARK: - Responder

    private func makeDetail(
        user: String? = "USER-1",
        role: UserRole = .registered,
        status: InvitationStatusEnum = .pendiente
    ) async -> InvitationViewModel {
        server.invitation = Invitation(id: "i", listingId: "l", titularUserId: "owner", recipientUserId: "user-1", status: status)
        server.listing = ListingWithProperty(id: "l")
        let session = UserSessionManager(authRepository: auth, supabaseRepository: server)
        if let user { session.updateLocalUser(User(id: user, role: role, createdAt: "2026-12-01T00:00:00+00:00")) }
        let vm = InvitationViewModel(id: "i", supabaseRepository: server, authRepository: auth, sessionManager: session)
        await vm.load()
        return vm
    }

    @Test("Al aceptar se vuelve a leer el rol")
    func accepts() async {
        let vm = await makeDetail()
        #expect(vm.canRespond)
        #expect(await vm.respond(accept: true))
        #expect(server.writes == ["respond i true"])
        #expect(auth.refreshes == 1)
        #expect(!vm.canRespond)
    }

    @Test("Al rechazar no cambia el rol")
    func rejects() async {
        let vm = await makeDetail()
        #expect(await !vm.respond(accept: false))
        #expect(vm.invitation?.status == .rechazada)
        #expect(auth.refreshes == 0)
    }

    @Test("El titular la ve, pero no puede responderla")
    func titular() async {
        let vm = await makeDetail(user: "owner", role: .leaseholder)
        #expect(vm.invitation != nil && !vm.canRespond)
        #expect(await !vm.respond(accept: true))
        #expect(server.writes.isEmpty)
    }

    @Test("Si se aceptó pero se perdió la respuesta, reintentar termina el proceso")
    func lostAnswer() async {
        let vm = await makeDetail()
        server.invitation?.status = .aceptada
        server.invitationError = .notPending
        #expect(await vm.respond(accept: true))
        #expect(auth.refreshes == 1)
    }

    @Test("Sin lugares se explica el motivo y la invitación sigue pendiente")
    func noSpots() async {
        let vm = await makeDetail()
        server.invitationError = .noSpots
        #expect(await !vm.respond(accept: true))
        #expect(vm.errorMessage == InvitationError.noSpots.errorDescription)
        #expect(vm.invitation?.status == .pendiente && vm.canRespond)
        #expect(auth.refreshes == 0)
    }

    // MARK: - Cancelar

    @Test("Solo la cancela quien la envió, mientras siga pendiente", arguments: [
        ("OWNER", .pendiente, true), ("OWNER", .aceptada, false), ("OWNER", .rechazada, false),
        ("USER-1", .pendiente, false), (nil, .pendiente, false)
    ] as [(String?, InvitationStatusEnum, Bool)])
    func canCancel(user: String?, status: InvitationStatusEnum, expected: Bool) async {
        let vm = await makeDetail(user: user, role: .leaseholder, status: status)
        #expect(vm.canCancel == expected)
        #expect(await vm.cancel() == expected)
        #expect(server.writes == (expected ? ["cancel i"] : []))
        #expect(vm.errorMessage == nil && !vm.isResponding)
    }

    @Test("Si falla, la invitación sigue y se muestra el error")
    func cancelFails() async {
        let vm = await makeDetail(user: "owner", role: .leaseholder)
        server.failingWrite = "cancel"
        #expect(await !vm.cancel())
        #expect(vm.errorMessage == L10n.string("invitation.error.cancel"))
        #expect(vm.canCancel && !vm.isResponding)
    }

    @Test("Si la aceptaron antes, se explica y se ve su nuevo estado")
    func cancelTooLate() async {
        let vm = await makeDetail(user: "owner", role: .leaseholder)
        server.invitation?.status = .aceptada
        server.invitationError = .notPending
        #expect(await !vm.cancel())
        #expect(vm.errorMessage == InvitationError.notPending.errorDescription)
        #expect(vm.invitation?.status == .aceptada && !vm.canCancel)
    }

    @Test("Si se canceló pero se perdió la respuesta, cuenta como cancelada")
    func cancelLostAnswer() async {
        let vm = await makeDetail(user: "owner", role: .leaseholder)
        server.invitation = nil
        server.failingWrite = "cancel"
        #expect(await vm.cancel())
        #expect(vm.errorMessage == nil)
    }

    // MARK: - Chat e inicio

    @Test("Solo el titular ve el botón de invitar, y no si ya hay una pendiente", arguments: [
        ("owner", false, true), ("user-1", false, false), ("owner", true, false)
    ])
    func chatButton(user: String, isPending: Bool, canInvite: Bool) async {
        server.chats = [ChatSummary(chatId: "c", listingId: "l", otherUserId: "x", otherName: "X", unreadCount: 0)]
        server.listing = ListingWithProperty(id: "l", userId: "owner")
        server.invitation = isPending ? Invitation(id: "i") : nil
        let vm = MessageViewModel(chatId: "c", supabaseRepository: server)
        let screen = Task { await vm.run(userId: user) }
        defer { screen.cancel() }

        #expect(await eventually { isPending ? vm.pendingInvitation != nil : server.calls.contains("listing l") })
        #expect(await eventually { (vm.invitableListing != nil) == canInvite })
    }

    @Test("El inquilino ve en Inicio los datos de su casa")
    func tenantHome() async {
        server.occupancy = HouseOccupant(id: "o", propertyId: "p", userId: "user-1", role: .tenant)
        auth.current = .authenticated(userId: "USER-1", email: nil, userData: User(id: "user-1"))
        let vm = HomeViewModel(supabaseRepository: server, authRepository: auth)
        vm.startObservingSession()
        #expect(await eventually { vm.hasLoaded && !vm.isLoading })
        #expect(server.calls.contains("payments p"))
    }
}
