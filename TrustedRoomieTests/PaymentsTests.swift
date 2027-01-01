//
//  PaymentsTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
import UIKit
@testable import TrustedRoomie

@MainActor
private final class FakeReceipts: PaymentReceiptRepository {
    var uploads: [String] = []
    var error: (any Error)?
    var whileUploading: (() async -> Void)?

    func upload(_ jpeg: Data, path: String) async throws {
        uploads.append(path)
        await whileUploading?()
        if let error { throw error }
    }

    func viewUrl(path: String) async throws -> URL {
        if let error { throw error }
        return try #require(URL(string: "https://firmada/\(path)"))
    }
}

@MainActor
struct PaymentsTests {
    private let server = FakeSupabaseRepository()
    private let receipts = FakeReceipts()
    private let auth = FakeAuthRepository()

    init() {
        server.members = [occupant("l"), occupant("t"), occupant("x", status: .salidaPropuesta)]
        server.pastMembers = [HouseOccupant(id: "o-ex", propertyId: "p", userId: "ex", user: OccupantUser(name: "Eva"))]
        server.payments = [SharedPayment(id: "g", propertyId: "p", name: "Gas", totalAmount: 100, dueDate: "2027-01-10")]
        server.shares = [share("l", .validado), share("t"), share("x")]
        server.propertySummary = PropertySummary(id: "p", name: "Casa", zone: nil, city: "CDMX", ownerLivesInProperty: true)
    }

    /// "l" es el titular; "t" y "x", inquilinos.
    private func makePayments(_ user: String) async -> PaymentsViewModel {
        server.occupancy = occupant(user)
        // Auth entrega el UUID en mayúsculas.
        auth.current = .authenticated(userId: user.uppercased(), email: nil, userData: User(id: user))
        let vm = PaymentsViewModel(supabaseRepository: server, receipts: receipts, authRepository: auth)
        #expect(await eventually { vm.hasLoaded && !vm.isLoading })
        return vm
    }

    private func occupant(_ user: String, status: OccupantStatusEnum = .activo) -> HouseOccupant {
        HouseOccupant(id: "o-\(user)", propertyId: "p", userId: user, role: user == "l" ? .leaseholder : .tenant, status: status)
    }

    private func share(_ user: String, _ status: PaymentShareStatusEnum = .pendiente, amount: Double = 33.33) -> SharedPaymentShare {
        SharedPaymentShare(
            id: "s-\(user)", sharedPaymentId: "g", userId: user, amount: amount,
            tenantConfirmed: status == .faltaTitular || status == .validado,
            titularConfirmed: status == .validado, status: status
        )
    }

    /// Parte de un gasto distinto de "g".
    private func part(
        _ payment: String, _ user: String, _ status: PaymentShareStatusEnum = .pendiente, amount: Double = 33.33
    ) -> SharedPaymentShare {
        var part = share(user, status, amount: amount)
        part.id = "\(payment)-\(user)"
        part.sharedPaymentId = payment
        return part
    }

    private func day(_ offset: Int) -> String {
        Calendar.current.date(byAdding: .day, value: offset, to: .now)!.sqlDay
    }

    private func photo() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 20))
        }.pngData()!
    }

    /// Titular con un gasto válido capturado.
    private func makeDraft() async -> PaymentsViewModel {
        let vm = await makePayments("l")
        vm.startPayment()
        vm.draftName = " Gas "
        vm.draftTotal = "900.50"
        vm.draftDueDate = .now
        return vm
    }

    // MARK: - Reglas

    @Test("Cada quien solo actúa sobre lo que le toca", arguments: PaymentShareStatusEnum.allCases)
    func actions(status: PaymentShareStatusEnum) async {
        let tenant = await makePayments("t"), titular = await makePayments("l")
        let pays = status == .pendiente || status == .faltaInquilino
        #expect(tenant.action(for: share("t", status)) == (pays ? .notify : nil))
        #expect(tenant.action(for: share("x", status)) == nil)
        #expect(titular.action(for: share("t", status)) == (status == .faltaTitular ? .review : nil))
        #expect(titular.action(for: share("l", status)) == nil)
    }

    @Test("El titular absorbe los centavos y quien ya salió no cuenta")
    func split() async throws {
        let vm = await makePayments("l")
        vm.draftTotal = "100"
        let split = try #require(vm.draftSplit)
        #expect(split.people == 3)
        #expect(split.each == Decimal(string: "33.33"))
        #expect(split.titular == Decimal(string: "33.34"))

        for total in ["", ".", "0", "0.00", "0.02", "0.005", "10000000000", "-3", "abc", "٣٠"] {
            vm.draftTotal = total
            #expect(vm.draftSplit == nil, "\(total)")
        }
        vm.draftTotal = "9999999999.99"
        #expect(vm.draftSplit != nil)
    }

    @Test("Sin inquilinos no se puede crear; el titular cuenta aunque no tenga ocupación")
    func noTenants() async {
        server.members = [occupant("l")]
        let vm = await makeDraft()
        #expect(!vm.hasTenants && vm.draftSplit == nil && !vm.canCreate)

        server.members = [occupant("t")]
        await vm.refresh()
        #expect(vm.draftSplit?.people == 2 && vm.canCreate)
    }

    @Test("Solo se crea con nombre, monto y fecha válidos, y solo el titular")
    func canCreate() async {
        let vm = await makeDraft()
        #expect(vm.canCreate)
        vm.draftName = "   "
        #expect(!vm.canCreate)
        vm.draftName = String(repeating: "a", count: 120)
        #expect(vm.canCreate)
        vm.draftName += "a"
        #expect(!vm.canCreate)
        vm.draftName = "Gas"
        vm.draftDueDate = .now.addingTimeInterval(-86_400 * 2)
        #expect(!vm.canCreate)
        vm.draftDueDate = nil
        #expect(!vm.canCreate)
        await vm.createPayment()
        #expect(server.writes.isEmpty)

        let tenant = await makePayments("t")
        tenant.startPayment()
        #expect(tenant.sheet == nil)
    }

    @Test("La lista empieza por lo pendiente que vence antes, sigue con lo liquidado más reciente y nombra a quien ya se fue")
    func list() async {
        server.payments = ["2027-01-10", "2026-11-01", "2027-03-01", "2026-12-01"].map { SharedPayment(id: $0, dueDate: $0) }
        server.shares = ["2026-11-01", "2026-12-01"].map { part($0, "t", .validado) } + [part("2027-01-10", "t"), part("2027-03-01", "t")]
        let vm = await makePayments("t")
        #expect(vm.payments(.all).map(\.id) == ["2027-01-10", "2027-03-01", "2026-12-01", "2026-11-01"])
        #expect(vm.name(of: share("ex")) == "Eva")
    }

    @Test("Si falla una lectura no se publican datos a medias y se conserva lo anterior")
    func partialLoad() async {
        let vm = await makePayments("t")
        server.payments = []
        server.canReadShares = false
        await vm.refresh()
        #expect(vm.loadFailed && !vm.isLoading)
        #expect(vm.house.payments.count == 1 && vm.house.shares.count == 3)
    }

    // MARK: - Crear

    @Test("Crear envía el monto exacto, el día local y el id en minúsculas; al guardar se cierra")
    func creates() async throws {
        let vm = await makeDraft()
        vm.draftTotal = "1234567.10"
        vm.draftDueDate = try #require(Calendar.current.date(from: DateComponents(year: 2099, month: 3, day: 9, hour: 23, minute: 30)))
        guard case .create(let id) = vm.sheet else { Issue.record("sin hoja"); return }
        #expect(id == id.lowercased())
        await vm.createPayment()
        #expect(server.writes == ["create \(id) p Gas 1234567.1 2099-03-09"])
        #expect(vm.sheet == nil && vm.draftName.isEmpty && vm.draftDueDate == nil && !vm.isSubmitting)
    }

    @Test("Un doble toque envía una sola vez")
    func doubleTap() async {
        let vm = await makeDraft()
        async let first: Void = vm.createPayment()
        async let second: Void = vm.createPayment()
        _ = await (first, second)
        #expect(server.writes.count == 1)
    }

    @Test("Un fallo de red conserva la hoja y lo capturado, y el reintento usa el mismo id")
    func createRetry() async {
        let vm = await makeDraft()
        let sheet = vm.sheet
        server.paymentError = URLError(.notConnectedToInternet)
        await vm.createPayment()
        #expect(vm.sheet == sheet && vm.draftName == " Gas " && vm.draftTotal == "900.50")
        #expect(vm.sheetErrorMessage == PaymentError.generic.errorDescription)

        server.paymentError = nil
        await vm.createPayment()
        #expect(server.writes.count == 2 && Set(server.writes).count == 1)
        #expect(vm.sheet == nil)
    }

    @Test("Si se perdió la respuesta pero se guardó, cuenta como éxito; si se editó después, no", arguments: [900.5, 800])
    func createLostAnswer(saved: Double) async {
        let vm = await makeDraft()
        guard case .create(let id) = vm.sheet else { Issue.record("sin hoja"); return }
        server.paymentError = URLError(.timedOut)
        server.onPaymentSaved = { [server] in
            server.payments = [SharedPayment(id: id.uppercased(), name: "Gas", totalAmount: saved, dueDate: Date.now.sqlDay)]
        }
        await vm.createPayment()
        #expect((vm.sheet == nil) == (saved == 900.5))
        #expect((vm.sheetErrorMessage == nil) == (saved == 900.5))
    }

    // MARK: - Avisar

    @Test("La foto se conserva al fallar y el reintento no la vuelve a subir")
    func reportRetry() async throws {
        let vm = await makePayments("t")
        vm.open(share("t"))
        await vm.attachReceipt { photo() }
        let receipt = try #require(vm.receipt)
        server.paymentError = URLError(.networkConnectionLost)
        await vm.reportPayment()
        #expect(vm.sheet == .notify(share("t")) && vm.receipt == receipt && vm.sheetErrorMessage != nil)

        server.paymentError = nil
        await vm.reportPayment()
        let path = try #require(receipts.uploads.first)
        #expect(receipts.uploads.count == 1)
        #expect(path.hasPrefix("t/s-t/") && path.hasSuffix(".jpg") && path == path.lowercased())
        #expect(server.writes == ["report s-t \(path)", "report s-t \(path)"])
        #expect(vm.sheet == nil && vm.receipt == nil)
    }

    @Test("Si falla la subida, el reintento usa la misma ruta; otra foto usa otra")
    func uploadRetry() async {
        let vm = await makePayments("t")
        vm.open(share("t"))
        await vm.attachReceipt { photo() }
        receipts.error = URLError(.timedOut)
        await vm.reportPayment()
        await vm.reportPayment()
        #expect(server.writes.isEmpty)
        #expect(receipts.uploads.count == 2 && Set(receipts.uploads).count == 1)

        await vm.attachReceipt { photo() }
        await vm.reportPayment()
        #expect(Set(receipts.uploads).count == 2)
    }

    @Test("El comprobante es opcional, se puede quitar y una foto ilegible se avisa")
    func optionalReceipt() async {
        let vm = await makePayments("t")
        vm.open(share("t"))
        await vm.attachReceipt { Data("hola".utf8) }
        #expect(vm.receipt == nil && !vm.isLoadingReceipt)
        #expect(vm.sheetErrorMessage == L10n.string("payments.receipt.read_error"))

        await vm.attachReceipt { photo() }
        vm.removeReceipt()
        await vm.reportPayment()
        #expect(receipts.uploads.isEmpty && server.writes == ["report s-t null"])
    }

    @Test("El aviso guardado sin respuesta cuenta como éxito")
    func reportLostAnswer() async {
        let vm = await makePayments("t")
        vm.open(share("t"))
        server.paymentError = URLError(.timedOut)
        server.onPaymentSaved = { [server] in server.shares = [share("t", .faltaTitular)] }
        await vm.reportPayment()
        #expect(vm.sheet == nil && vm.errorMessage == nil)
        #expect(vm.house.shares.map(\.status) == [.faltaTitular])
    }

    @Test("La ruta del comprobante va en minúsculas")
    func receiptPath() {
        let path = PaymentReceiptRepositoryImpl.newPath(userId: "ABC-1", shareId: "DEF-2")
        #expect(path.hasPrefix("abc-1/def-2/") && path == path.lowercased())
    }

    // MARK: - Revisar

    @Test("Validar y rechazar cierran la hoja", arguments: [true, false])
    func reviews(accept: Bool) async {
        let vm = await makePayments("l")
        vm.open(share("t", .faltaTitular))
        #expect(vm.reviewedReceipt == .none)
        await vm.reviewPayment(accept: accept)
        #expect(server.writes == ["review s-t \(accept)"] && vm.sheet == nil)
    }

    @Test("El comprobante se puede reintentar")
    func reviewedReceipt() async throws {
        let vm = await makePayments("l")
        receipts.error = URLError(.timedOut)
        vm.open(share("t", .faltaTitular).copy(evidenceUrl: "t/s-t/1.jpg"))
        #expect(await eventually { vm.reviewedReceipt == .failed })
        receipts.error = nil
        await vm.loadReviewedReceipt()
        #expect(vm.reviewedReceipt == .loaded(try #require(URL(string: "https://firmada/t/s-t/1.jpg"))))
    }

    @Test("Una dirección completa se usa tal cual")
    func testDataUrl() async throws {
        let url = "https://picsum.photos/1"
        #expect(try await PaymentReceiptRepositoryImpl().viewUrl(path: url).absoluteString == url)
    }

    // MARK: - Eliminar

    @Test("Solo el titular elimina un gasto, mientras nadie más haya avisado; la renta nunca")
    func canDelete() async {
        let titular = await makePayments("l")
        let gas = server.payments[0]
        // La parte del titular ya está confirmada y no cuenta.
        #expect(titular.canDelete(gas))
        var rent = gas
        rent.rentMonth = "2027-01-01"
        #expect(!titular.canDelete(rent))

        let tenant = await makePayments("t")
        #expect(!tenant.canDelete(gas))
        await tenant.deletePayment(gas)
        #expect(server.writes.isEmpty)
    }

    @Test("Con un pago ajeno avisado o confirmado no se elimina", arguments: [PaymentShareStatusEnum.faltaTitular, .validado])
    func cannotDeletePaid(status: PaymentShareStatusEnum) async {
        server.shares = [share("l", .validado), share("t", status), share("x")]
        let vm = await makePayments("l")
        #expect(!vm.canDelete(server.payments[0]))
    }

    @Test("Eliminar quita el gasto, también si se perdió la respuesta", arguments: [false, true])
    func deletes(lostAnswer: Bool) async {
        let vm = await makePayments("l")
        server.paymentError = lostAnswer ? URLError(.timedOut) : nil
        server.onPaymentSaved = { [server] in server.payments = [] }
        await vm.deletePayment(server.payments[0])
        #expect(server.writes == ["delete g"])
        #expect(vm.house.payments.isEmpty && vm.errorMessage == nil && !vm.isSubmitting)
    }

    @Test("Si no se pudo eliminar, el gasto sigue y se explica el motivo")
    func deleteFails() async {
        let vm = await makePayments("l")
        server.paymentError = PaymentError.paymentInUse
        await vm.deletePayment(server.payments[0])
        #expect(vm.house.payments.map(\.id) == ["g"])
        #expect(vm.errorMessage == PaymentError.paymentInUse.errorDescription)
    }

    // MARK: - Resultados tardíos

    @Test("El resultado no cierra otra hoja; su error se muestra en la pestaña", arguments: [false, true])
    func otherSheet(fails: Bool) async {
        let vm = await makeDraft()
        server.paymentError = fails ? PaymentError.invalidName : nil
        server.whileSaving = {
            vm.closeSheet()
            vm.startPayment()
            vm.draftName = "Agua"
        }
        await vm.createPayment()
        #expect(vm.sheet != nil && vm.draftName == "Agua" && vm.sheetErrorMessage == nil)
        #expect(vm.errorMessage == (fails ? PaymentError.invalidName.errorDescription : nil))
    }

    @Test("Al cambiar de cuenta, el envío anterior no avisa ni toca nada")
    func otherAccount() async {
        let vm = await makePayments("t")
        vm.open(share("t"))
        await vm.attachReceipt { photo() }
        receipts.whileUploading = { [server] in
            server.occupancy = occupant("x")
            vm.applySession(.authenticated(userId: "X", email: nil, userData: User(id: "x")))
            _ = await eventually { vm.hasLoaded }
            vm.open(share("x"))
        }
        await vm.reportPayment()
        #expect(server.writes.isEmpty)
        #expect(vm.sheet == .notify(share("x")) && !vm.isSubmitting)
        #expect(vm.sheetErrorMessage == nil && vm.errorMessage == nil)
    }

    // MARK: - Errores

    @Test("Cada error tiene su texto", arguments: PaymentError.allCases)
    func errors(error: PaymentError) async {
        let vm = await makeDraft()
        server.paymentError = error
        await vm.createPayment()
        #expect(vm.sheetErrorMessage == error.errorDescription)
        #expect(vm.sheetErrorMessage?.contains("payments.error") == false)
    }

    // MARK: - Renta

    private let month = Date.thisSQLMonth

    private func rentPayment(_ id: String, _ offset: Int = 0, issued: Bool = true, due: Int = 3) -> SharedPayment {
        SharedPayment(
            id: id, propertyId: "p", name: "Renta", totalAmount: 9000, dueDate: day(due + offset * 30),
            rentMonth: month.addingMonths(offset), rentIssued: issued
        )
    }

    private func setRent(_ payments: [SharedPayment] = [], _ shares: [SharedPaymentShare] = []) {
        server.rent = HouseRent(propertyId: "p", total: 9000, dueDay: 5, firstMonth: month)
        server.payments = payments
        server.shares = shares
    }

    @Test("Sumar meses cruza el año")
    func months() {
        #expect("2026-12-01".addingMonths(1) == "2027-01-01")
        #expect("2026-07-01".addingMonths(12) == "2027-07-01")
    }

    @Test("El reparto toma primero los montos propios y avisa lo que falta o sobra")
    func rentSplit() async throws {
        let vm = await makePayments("l")
        vm.startRent()
        #expect(vm.sheet == .rent && !vm.canSaveRent)
        vm.draftTotal = "100"
        #expect(vm.draftRent?.each == Decimal(string: "33.33"))
        vm.draftRentAmounts["t"] = "40"
        #expect(vm.draftRent?.each == 30 && vm.draftRent?.amounts == ["t": 40] && vm.canSaveRent)
        // Cero es un monto propio.
        vm.draftRentAmounts["x"] = "0"
        #expect(vm.draftRent?.each == 60)
        vm.draftRentAmounts["x"] = "60.01"
        #expect(try #require(vm.draftRent).unassigned < 0 && !vm.canSaveRent)
        vm.draftRentAmounts["x"] = "abc"
        #expect(vm.draftRent == nil)
        vm.draftRentAmounts["x"] = ""
        for day in ["", "0", "29"] {
            vm.draftDueDay = day
            #expect(!vm.canSaveRent, "\(day)")
        }

        server.propertySummary?.ownerLivesInProperty = false
        await vm.refresh()
        vm.draftDueDay = "5"
        vm.draftRentAmounts["x"] = "10"
        #expect(vm.draftRent?.each == nil && vm.draftRent?.unassigned == 50 && vm.canSaveRent)
    }

    @Test("Guardar la renta envía todo junto; el formulario trae lo vigente desde el mes sin cobrar")
    func savesRent() async {
        setRent([rentPayment("r")], [part("r", "t")])
        server.rentAmounts = [
            HouseRentAmount(userId: "t", fromMonth: month, amount: 2000),
            HouseRentAmount(userId: "t", fromMonth: month.addingMonths(1), amount: 2500.5),
            HouseRentAmount(userId: "x", fromMonth: month, amount: 0)
        ]
        let vm = await makePayments("l")
        vm.startRent()
        #expect(vm.draftRentMonth == month.addingMonths(1))
        #expect(vm.draftTotal == "9000" && vm.draftDueDay == "5" && vm.draftRentAmounts == ["t": "2500.5", "x": "0"])
        vm.draftRentAmounts["x"] = ""
        await vm.saveRent()
        #expect(server.writes == ["rent p 9000 5 [\"t=2500.5\"]"])
        #expect(vm.sheet == nil && vm.draftRentAmounts.isEmpty)

        let tenant = await makePayments("t")
        tenant.startRent()
        tenant.startExempt()
        #expect(tenant.sheet == nil)
    }

    @Test("Si falla, la renta conserva la hoja y lo capturado")
    func rentFails() async {
        let vm = await makePayments("l")
        vm.startRent()
        vm.draftTotal = "9000"
        server.paymentError = PaymentError.rentBelowCustom
        await vm.saveRent()
        #expect(vm.sheet == .rent && vm.draftTotal == "9000")
        #expect(vm.sheetErrorMessage == PaymentError.rentBelowCustom.errorDescription)
    }

    @Test("Adelantar crea la parte del siguiente mes y abre la hoja de siempre")
    func advances() async {
        setRent([rentPayment("r")], [part("r", "t")])
        let vm = await makePayments("t")
        // Primero la que ya debe.
        #expect(vm.nextAdvanceMonth == nil)
        await vm.advanceRent()
        #expect(server.writes.isEmpty)

        server.shares = [part("r", "t", .faltaTitular)]
        await vm.refresh()
        let next = month.addingMonths(1)
        #expect(vm.nextAdvanceMonth == next)
        server.onPaymentSaved = { [server] in
            server.payments.append(self.rentPayment("n", 1, issued: false))
            server.shares.append(self.part("n", "t"))
        }
        await vm.advanceRent()
        #expect(server.writes == ["advance p \(next)"])
        #expect(vm.sheet == .notify(part("n", "t")))
    }

    @Test("Si adelantar falla, el error va a la pestaña")
    func advanceFails() async {
        setRent()
        let vm = await makePayments("t")
        server.paymentError = PaymentError.nothingToPay
        await vm.advanceRent()
        #expect(vm.sheet == nil && vm.errorMessage == PaymentError.nothingToPay.errorDescription)
    }

    @Test("Un mes adelantado solo lo ve quien lo adelantó, y su total no es el de la casa")
    func advancedMonth() async {
        setRent([rentPayment("n", 1, issued: false)], [part("n", "x", .validado, amount: 3000)])
        let other = await makePayments("t"), own = await makePayments("x"), titular = await makePayments("l")
        #expect(other.payments(.all).isEmpty)
        #expect(own.payments(.all).count == 1 && titular.payments(.all).count == 1)
        #expect(titular.house.payments[0].total(with: titular.house.shares) == 3000)
        #expect(rentPayment("r").total(with: []) == 9000)
    }

    @Test("Se exenta lo que nadie ha avisado, también a quien se fue debiendo; lo exento no cuenta como cobrado")
    func exempts() async {
        var paid = part("r", "x", .validado, amount: 3000)
        paid.titularConfirmedAt = Date.now.ISO8601Format()
        setRent([rentPayment("r")], [part("r", "t"), paid, part("r", "ex")])
        let vm = await makePayments("l")
        #expect(vm.progress.paid == 3000)
        #expect(vm.exemptablePeople.map(\.userId) == ["t", "x", "ex"])
        #expect(vm.exemptableMonths(of: "t").first == month && vm.exemptableMonths(of: "t").count == 13)
        #expect(vm.exemptableMonths(of: "x").first == month.addingMonths(1))
        #expect(vm.exemptableMonths(of: "ex") == [month])

        vm.startExempt()
        #expect(!vm.canExempt)
        vm.draftPersonId = "t"
        vm.draftMonth = month
        await vm.exemptRent()
        #expect(server.writes == ["exempt p t \(month)"] && vm.sheet == nil)

        server.shares[1].exemptedAt = paid.titularConfirmedAt
        await vm.refresh()
        #expect(vm.progress.paid == 0)
    }

    @Test("El titular salda lo que debe quien ya se fue, sin contarlo entre los avisos por revisar")
    func settles() async {
        server.shares.append(share("ex"))
        let vm = await makePayments("l")
        #expect(vm.action(for: share("ex")) == .settle && vm.sharesToAct.isEmpty)
        #expect(vm.action(for: share("ex", .validado)) == nil)
        vm.open(share("ex"))
        await vm.settleShare()
        #expect(server.writes == ["settle s-ex"] && vm.sheet == nil)
    }

    // MARK: - Incidentes

    private func incident(by user: String = "t", _ status: IncidentStatusEnum = .abierto) -> Incident {
        Incident(id: "i", propertyId: "p", reportedByUserId: user, title: "Fuga", status: status)
    }

    /// Inquilino con un incidente válido capturado.
    private func makeIncidentDraft() async -> PaymentsViewModel {
        let vm = await makePayments("t")
        vm.startIncident()
        vm.draftName = " Fuga "
        vm.draftCategory = .servicioNuevo
        vm.draftDescription = "\nEn la cocina "
        return vm
    }

    @Test("Un incidente pide categoría, título de 1 a 150 y descripción de 1 a 1000, sin contar espacios sobrantes")
    func canCreateIncident() async {
        let vm = await makeIncidentDraft()
        #expect(vm.canCreateIncident)
        vm.draftCategory = nil
        #expect(!vm.canCreateIncident)
        vm.draftCategory = .multa

        for (text, valid) in [("", false), (" \n ", false), ("a", true)] {
            vm.draftName = text
            #expect(vm.canCreateIncident == valid)
            vm.draftName = "Fuga"
            vm.draftDescription = text
            #expect(vm.canCreateIncident == valid)
            vm.draftDescription = "Cocina"
        }
        // El servidor cuenta 2 caracteres en 👍🏽.
        for (unit, length) in [("a", 1), ("👍🏽", 2)] {
            vm.draftName = " " + String(repeating: unit, count: 150 / length) + " "
            vm.draftDescription = " " + String(repeating: unit, count: 1000 / length) + " "
            #expect(vm.canCreateIncident)
            vm.draftName += "a"
            #expect(!vm.canCreateIncident)
            vm.draftName = "Fuga"
            vm.draftDescription += "a"
            #expect(!vm.canCreateIncident)
        }
    }

    @Test("Quien vive en la casa puede reportar, también el titular; sin casa, no")
    func canReport() async {
        for user in ["l", "t", "x"] {
            let vm = await makePayments(user)
            vm.startIncident()
            #expect(vm.sheet != nil)
        }
        let vm = await makePayments("t")
        server.occupancy = nil
        await vm.refresh()
        vm.startIncident()
        #expect(vm.sheet == nil && !vm.canResolve(incident()))
    }

    @Test("Solo el titular o quien reportó resuelve, y solo si está abierto")
    func canResolve() async {
        let titular = await makePayments("l"), author = await makePayments("t"), other = await makePayments("x")
        #expect(titular.canResolve(incident()) && author.canResolve(incident()) && author.canResolve(incident(by: "T")))
        #expect(!other.canResolve(incident()))
        #expect(!titular.canResolve(incident(by: "t", .resuelto)) && !author.canResolve(incident(by: "t", .resuelto)))
        await other.resolve(incident())
        #expect(server.writes.isEmpty)
    }

    @Test("Reportar conserva lo escrito al fallar y el reintento usa el mismo id")
    func incidentRetry() async {
        let vm = await makeIncidentDraft()
        guard case .incident(let id) = vm.sheet else { Issue.record("sin hoja"); return }
        #expect(id == id.lowercased())
        server.paymentError = URLError(.notConnectedToInternet)
        await vm.createIncident()
        #expect(vm.sheet == .incident(id: id) && vm.draftName == " Fuga " && vm.draftCategory == .servicioNuevo)
        #expect(vm.draftDescription == "\nEn la cocina " && vm.sheetErrorMessage == PaymentError.generic.errorDescription)

        server.paymentError = nil
        await vm.createIncident()
        let call = "incident \(id) p Fuga Servicio nuevo En la cocina"
        #expect(server.writes == [call, call])
        #expect(vm.sheet == nil && vm.draftName.isEmpty && vm.draftCategory == nil && vm.draftDescription.isEmpty)
    }

    @Test("Un doble toque reporta y resuelve una sola vez")
    func incidentDoubleTap() async {
        let vm = await makeIncidentDraft()
        async let first: Void = vm.createIncident()
        async let second: Void = vm.createIncident()
        _ = await (first, second)
        #expect(server.writes.count == 1)

        async let third: Void = vm.resolve(incident())
        async let fourth: Void = vm.resolve(incident())
        _ = await (third, fourth)
        #expect(server.writes.count == 2 && server.writes.last == "resolve i")
    }

    @Test("Un incidente guardado sin respuesta cuenta como éxito y actualiza la lista")
    func incidentLostAnswer() async {
        let vm = await makeIncidentDraft()
        guard case .incident(let id) = vm.sheet else { Issue.record("sin hoja"); return }
        server.paymentError = URLError(.timedOut)
        server.onPaymentSaved = { [server] in
            server.incidents = [Incident(id: id, title: "Fuga", category: .servicioNuevo, description: "En la cocina")]
        }
        await vm.createIncident()
        #expect(vm.sheet == nil && vm.house.incidents.map(\.id) == [id])

        server.onPaymentSaved = { [server] in server.incidents = [incident(by: "t", .resuelto)] }
        await vm.resolve(incident())
        #expect(vm.errorMessage == nil && vm.house.incidents.map(\.status) == [.resuelto])
    }

    @Test("La fecha de un incidente es la del día local, también cerca de la medianoche", arguments: [(0, 15), (23, 45)])
    func incidentDate(hour: Int, minute: Int) throws {
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: hour, minute: minute)))
        let utc = date.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true))
        for timestamp in [utc, utc.replacingOccurrences(of: "Z", with: "+00:00"), date.ISO8601Format()] {
            #expect(timestamp.shortSQLDate == "2026-12-28".shortSQLDate)
        }
    }

    @Test("Cada error de incidentes tiene su texto, en la hoja o en la pestaña", arguments: IncidentError.allCases)
    func incidentErrors(error: IncidentError) async {
        let vm = await makeIncidentDraft()
        server.paymentError = error
        await vm.createIncident()
        #expect(vm.sheetErrorMessage == error.errorDescription && vm.sheet != nil)
        #expect(vm.sheetErrorMessage?.contains("incidents.error") == false)

        vm.closeSheet()
        await vm.resolve(incident())
        #expect(vm.errorMessage == error.errorDescription && vm.sheetErrorMessage == nil && !vm.isSubmitting)
    }

    // MARK: - Resumen y filtros

    @Test("Un gasto está al día cuando tiene partes y todas están validadas, para ambos roles", arguments: ["l", "t"])
    func filters(user: String) async {
        server.payments += [
            SharedPayment(id: "sin-partes", propertyId: "p", name: "Luz", dueDate: "2027-02-01"),
            SharedPayment(id: "listo", propertyId: "p", name: "Agua", dueDate: "2027-01-01")
        ]
        server.shares = [
            share("l", .validado), share("t", .validado), share("x", .faltaTitular),
            part("listo", "l", .validado), part("listo", "t", .validado)
        ]
        let vm = await makePayments(user)
        #expect(vm.payments(.pending).map(\.id) == ["g", "sin-partes"])
        #expect(vm.payments(.settled).map(\.id) == ["listo"])
        #expect(vm.payments(.all).map(\.id) == ["g", "sin-partes", "listo"])
    }

    @Test("Pagos e Inicio muestran las mismas cifras", arguments: [("l", 100.1, 99.8, 50), ("t", 100.1, 66.5, 60)])
    func summary(user: String, paid: Double, pending: Double, percent: Int) async throws {
        let lastMonth = try #require(Calendar.current.date(byAdding: .month, value: -1, to: .now))
        func paidOn(_ date: Date, _ share: SharedPaymentShare) -> SharedPaymentShare {
            share.copy(titularConfirmedAt: date.ISO8601Format())
        }
        server.shares = [
            paidOn(.now, part("a", "t", .validado, amount: 100.1)), paidOn(lastMonth, part("b", "t", .validado, amount: 500)),
            part("c", "t", .pendiente, amount: 33.3), part("d", "t", .faltaTitular, amount: 33.2),
            part("d", "x", .faltaInquilino, amount: 33.3), part("d", "l", .pendiente, amount: 900)
        ]
        let payments = await makePayments(user)
        let home = HomeViewModel(supabaseRepository: server, authRepository: auth)
        home.startObservingSession()
        #expect(await eventually { home.hasLoaded && !home.isLoading })

        #expect(payments.progress.paid == paid && home.state.paid == paid)
        #expect(payments.progress.pending == pending && home.state.pending == pending)
        #expect(payments.progress.percent == percent && home.state.percent == percent)
    }

    @Test("El estado sale de la parte del inquilino o de las de los demás para el titular; lo que vence hoy no está vencido")
    func statusPerRole() async {
        let cases: [(id: String, due: Int, l: PaymentShareStatusEnum, t: PaymentShareStatusEnum?, tenant: BalanceStatus?, titular: BalanceStatus?)] = [
            ("vencido", -1, .validado, .pendiente, .overdue, .overdue),
            ("hoy", 0, .validado, .faltaInquilino, .pending, .pending),
            ("reportado", -1, .validado, .faltaTitular, .inReview, .inReview),
            ("solo-titular", -1, .pendiente, .validado, .upToDate, .upToDate),
            ("sin-inquilino", -1, .pendiente, nil, nil, nil)
        ]
        server.payments = cases.map { SharedPayment(id: $0.id, totalAmount: 100, dueDate: day($0.due)) }
        server.shares = cases.flatMap { item in
            [part(item.id, "l", item.l, amount: 60)] + (item.t.map { [part(item.id, "t", $0, amount: 40)] } ?? [])
        }
        let tenant = await makePayments("t"), titular = await makePayments("l")
        for (item, payment) in zip(cases, server.payments) {
            #expect(tenant.status(of: payment) == item.tenant, "\(item.id)")
            #expect(titular.status(of: payment) == item.titular, "\(item.id)")
            #expect(tenant.ownAmount(of: payment) == (item.t == nil ? nil : 40), "\(item.id)")
            #expect(titular.ownAmount(of: payment) == nil, "\(item.id)")
        }
    }

    @Test("Lo que espera a cada rol va por vencimiento y, si coincide, por id")
    func sharesToAct() async {
        server.payments = [("c", 5), ("b", 1), ("a", 1), ("z", -3)].map { SharedPayment(id: $0, dueDate: day($1)) }
        server.shares = [
            part("c", "t"), part("b", "t", .faltaInquilino), part("a", "t"), part("z", "t", .faltaTitular),
            part("c", "x", .faltaTitular), part("a", "l"), part("b", "x")
        ]
        #expect(await makePayments("t").sharesToAct.map(\.id) == ["a-t", "b-t", "c-t"])
        #expect(await makePayments("l").sharesToAct.map(\.id) == ["z-t", "c-x"])
    }

    @Test("Los incidentes abiertos van antes que los resueltos, y en cada grupo el más reciente primero")
    func incidentOrder() async {
        server.incidents = [("1", 1, true), ("2", 4, false), ("3", 3, true), ("4", 2, false), ("5", 3, true)].map { id, day, isOpen in
            Incident(id: id, status: isOpen ? .abierto : .resuelto, createdAt: "2026-12-0\(day)T10:00:00+00:00")
        }
        #expect(await makePayments("t").incidents.map(\.id) == ["5", "3", "1", "2", "4"])
    }

    @Test("Resolver desde la hoja la cierra; si falla, sigue abierta con el error dentro")
    func resolveSheet() async {
        server.incidents = [incident()]
        let vm = await makePayments("l")
        vm.startResolve(incident(by: "t", .resuelto))
        #expect(vm.sheet == nil)

        vm.startResolve(incident())
        server.paymentError = IncidentError.notAllowed
        await vm.resolve(incident())
        #expect(vm.sheet == .resolve(incident()) && !vm.isSubmitting && vm.errorMessage == nil)
        #expect(vm.sheetErrorMessage == IncidentError.notAllowed.errorDescription)

        server.paymentError = nil
        await vm.resolve(incident())
        #expect(vm.sheet == nil && vm.sheetErrorMessage == nil && vm.errorMessage == nil)
        #expect(server.writes == ["resolve i", "resolve i"])
    }

    @Test("Completar una tarea desde Inicio la guarda, o avisa si falla")
    func homeTask() async {
        server.occupancy = occupant("t")
        server.tasks = [HouseTask(id: "1", propertyId: "p", title: "Basura", assignedToUserId: "t")]
        auth.current = .authenticated(userId: "T", email: nil, userData: User(id: "t"))
        let vm = HomeViewModel(supabaseRepository: server, authRepository: auth)
        vm.startObservingSession()
        #expect(await eventually { vm.state.uncompletedTasks.count == 1 && !vm.isLoading })

        server.failingWrite = "done"
        await vm.setDone(vm.state.uncompletedTasks[0], true)
        #expect(vm.errorMessage != nil && vm.state.uncompletedTasks.count == 1)

        server.failingWrite = nil
        await vm.setDone(vm.state.uncompletedTasks[0], true)
        #expect(vm.state.uncompletedTasks.map(\.done) == [true])
        await vm.refresh()
        #expect(vm.state.uncompletedTasks.isEmpty)
    }

    // MARK: - Inicio

    @Test("Lo cobrado excluye al titular, otros meses y lo no validado")
    func collected() throws {
        func paid(_ user: String, _ amount: Double, _ date: Date, _ status: PaymentShareStatusEnum = .validado) -> SharedPaymentShare {
            share(user, status, amount: amount).copy(titularConfirmedAt: date.ISO8601Format())
        }
        let lastMonth = try #require(Calendar.current.date(byAdding: .month, value: -1, to: .now))
        let state = HomeUiState(user: User(id: "L", role: .leaseholder), shares: [
            paid("l", 33.34, .now), paid("t", 33.33, .now), paid("x", 0.1, .now), paid("x", 500, lastMonth),
            paid("t", 70, .now, .faltaTitular)
        ])
        #expect(state.paid == 33.43)
        #expect(state.toConfirm == 1)
    }

    @Test("Inicio omite lo validado y ordena primero el más próximo")
    func pending() {
        let payments = [("a", "2027-03-01"), ("g", "2027-01-01"), ("b", "2027-02-01")].map { SharedPayment(id: $0, dueDate: $1) }
        var state = HomeUiState(upcomingPayments: payments, shares: [share("l", .validado), share("t", .validado)])
        #expect(state.pendingPayments.map(\.id) == ["b", "a"])
        state.shares[1].status = .faltaTitular
        #expect(state.pendingPayments.map(\.id) == ["g", "b", "a"])
    }

    @Test("Los plurales cuentan personas")
    func plurals() {
        #expect(L10n.Payments.split(people: 3, each: "$33.33").contains("3 "))
        #expect(L10n.Payments.split(people: 3, each: "$33.33").contains("$33.33"))
        #expect(L10n.Home.pendingConfirmations(1) != L10n.Home.pendingConfirmations(2).replacingOccurrences(of: "2", with: "1"))
    }
}
