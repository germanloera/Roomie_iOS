//
//  PaymentsViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation
import PhotosUI
import SwiftUI

/// Lo que el usuario puede hacer con la parte de alguien en un gasto.
public enum ShareAction: Hashable, Sendable {
    case notify, review
    /// Cerrar lo que debe alguien que ya no vive en la casa.
    case settle
}

/// Hoja abierta en la pestaña de pagos.
public enum PaymentSheet: Identifiable, Hashable, Sendable {
    /// El id es el del gasto nuevo: se conserva al reintentar para no duplicarlo.
    case create(id: String)
    case notify(SharedPaymentShare)
    case review(SharedPaymentShare)
    /// El id es el del incidente nuevo: se conserva al reintentar para no duplicarlo.
    case incident(id: String)
    /// Pide confirmar que el incidente quedó resuelto.
    case resolve(Incident)
    case rent
    case exempt
    /// Pide confirmar que se cierra lo que debe alguien que ya se fue.
    case settle(SharedPaymentShare)

    public var id: String {
        switch self {
        case .create(let id): "create_\(id)"
        case .notify(let share): "notify_\(share.id)"
        case .review(let share): "review_\(share.id)"
        case .incident(let id): "incident_\(id)"
        case .resolve(let incident): "resolve_\(incident.id)"
        case .rent: "rent"
        case .exempt: "exempt"
        case .settle(let share): "settle_\(share.id)"
        }
    }
}

/// Lo que paga cada inquilino y lo que paga el titular, que absorbe los centavos.
nonisolated public struct PaymentSplit: Hashable, Sendable {
    public let people: Int
    public let each: Decimal
    public let titular: Decimal

    /// Las mismas reglas que `create_shared_payment`. Es nil si el monto no sirve o no hay inquilinos.
    init?(total: Decimal?, people: Int) {
        guard let total, people > 1, total > 0, total < 10_000_000_000, total == total.roundedDownToCents else { return nil }
        let each = (total / Decimal(people)).roundedDownToCents
        guard each > 0 else { return nil }
        self.people = people
        self.each = each
        self.titular = total - each * Decimal(people - 1)
    }
}

nonisolated private extension Decimal {
    var roundedDownToCents: Decimal {
        var value = self, result = Decimal()
        NSDecimalRound(&result, &value, 2, .down)
        return result
    }
}

public enum PaymentFilter: CaseIterable, Sendable {
    case all, pending, settled

    var label: LocalizedStringKey {
        switch self {
        case .all: "payments.filter.all"
        case .pending: "payments.filter.pending"
        case .settled: "payments.filter.settled"
        }
    }
}

/// Comprobante que revisa el titular.
public enum ReceiptState: Hashable, Sendable {
    case none, loading, failed
    case loaded(URL)
}

/// Estado de los pagos compartidos de la casa y de sus hojas.
@Observable
@MainActor
public final class PaymentsViewModel {

    /// Datos de la casa. Se publican juntos para no mostrar gastos sin sus partes.
    struct House {
        var occupancy: HouseOccupant?
        var payments: [SharedPayment] = []
        var shares: [SharedPaymentShare] = []
        var members: [HouseOccupant] = []
        var pastMembers: [HouseOccupant] = []
        var incidents: [Incident] = []
        var rent: HouseRent?
        var rentAmounts: [HouseRentAmount] = []
        /// Solo se lee para el titular.
        var ownerPaysRent = false

        /// Lo ya cobrado, adelantado o exento de una persona en la renta de un mes.
        func rentShares(of userId: String, month: String) -> [SharedPaymentShare] {
            let ids = Set(payments.filter { $0.rentMonth == month }.map(\.id))
            return shares.filter { $0.belongs(to: userId) && ids.contains($0.sharedPaymentId) }
        }

        /// Monto propio vigente en un mes. Nil si paga parte igual.
        func customRent(of userId: String, month: String) -> Double? {
            rentAmounts.filter { $0.userId.lowercased() == userId.lowercased() && $0.fromMonth <= month }
                .max { $0.fromMonth < $1.fromMonth }?.amount
        }

        /// Un mes emitido ya se cobró a toda la casa.
        func isRentIssued(_ month: String) -> Bool {
            payments.contains { $0.rentMonth == month && $0.rentAdjustment != true && $0.rentIssued == true }
        }
    }

    // MARK: - Estado de la pestaña

    /// Sección a la vista. Está aquí para que Inicio y los avisos puedan elegirla.
    public var section = PaymentsDestination.services
    private(set) var house = House()
    public private(set) var isLoading = false
    public private(set) var hasLoaded = false
    public private(set) var loadFailed = false
    /// Error de un envío cuya hoja ya se cerró.
    public var errorMessage: String?

    // MARK: - Hojas

    public private(set) var sheet: PaymentSheet?
    public private(set) var isSubmitting = false
    public private(set) var sheetErrorMessage: String?

    /// Nombre del gasto o título del incidente.
    public var draftName = ""
    public var draftTotal = ""
    public var draftDueDate: Date?
    public var draftCategory: IncidentCategoryEnum?
    public var draftDescription = ""
    public var draftDueDay = ""
    /// Montos propios de la renta por usuario. Vacío es parte igual.
    public var draftRentAmounts: [String: String] = [:]
    public var draftPersonId: String?
    public var draftMonth: String?

    /// JPEG elegido como comprobante.
    public private(set) var receipt: Data?
    public private(set) var isLoadingReceipt = false
    public private(set) var reviewedReceipt = ReceiptState.none
    /// Identifica la carga vigente del comprobante, elegido o por revisar.
    public private(set) var receiptRevision = 0
    /// Se decide al elegir la foto: un reintento usa la misma ruta y no deja copias.
    @ObservationIgnored private var receiptPath: String?
    @ObservationIgnored private var isReceiptUploaded = false

    // MARK: - Dependencias

    private let repository: any SupabaseRepositoryProtocol
    private let receipts: any PaymentReceiptRepository
    private let authRepository: any AuthRepository
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    @ObservationIgnored private var userId: String?
    /// Identifica la carga vigente; las respuestas de cargas anteriores se descartan.
    @ObservationIgnored private var loadRevision = 0
    /// Identifica el envío vigente; cambia al salir de la cuenta para ignorar su resultado.
    @ObservationIgnored private var submitRevision = 0

    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        receipts: any PaymentReceiptRepository = PaymentReceiptRepositoryImpl(),
        authRepository: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.repository = supabaseRepository
        self.receipts = receipts
        self.authRepository = authRepository
        startObservingSession()
    }

    deinit {
        sessionTaskHolder.cancel()
    }

    private func startObservingSession() {
        let sessions = authRepository.session
        sessionTaskHolder.task = Task { [weak self] in
            for await session in sessions {
                guard let self, !Task.isCancelled else { break }
                self.applySession(session)
            }
        }
    }

    func applySession(_ session: UserSession) {
        switch session {
        case .authenticated(let id, _, _):
            // La sesión se vuelve a emitir al renovar el token; solo se recarga si cambió el usuario.
            let newId = id.lowercased()
            guard newId != userId else { return }
            clear()
            userId = newId
            Task { await refresh() }
        case .guest, .anonymous, .error:
            clear()
            section = .services
        case .loading:
            break
        }
    }

    private func clear() {
        loadRevision += 1
        submitRevision += 1
        userId = nil
        house = House()
        isLoading = false
        hasLoaded = false
        loadFailed = false
        isSubmitting = false
        errorMessage = nil
        closeSheet()
    }
}

// MARK: - Carga

extension PaymentsViewModel {

    public func refresh() async {
        _ = await load()
    }

    /// Devuelve lo leído aunque otra carga más reciente ya lo haya reemplazado, o nil si falló.
    private func load() async -> House? {
        guard let userId else { return nil }
        loadRevision += 1
        let revision = loadRevision
        isLoading = true

        do {
            let loaded = try await fetchHouse(userId: userId)
            guard revision == loadRevision else { return loaded }
            if hasLoaded, loaded.occupancy?.propertyId != house.occupancy?.propertyId { closeSheet() }
            house = loaded
            hasLoaded = true
            loadFailed = false
            isLoading = false
            return loaded
        } catch {
            e("PaymentsViewModel -> load", error: error)
            guard revision == loadRevision else { return nil }
            loadFailed = true
            isLoading = false
            return nil
        }
    }

    private func fetchHouse(userId: String) async throws -> House {
        guard let occupancy = try await repository.getUserOccupancy(userId: userId) else { return House() }
        let id = occupancy.propertyId
        async let payments = repository.getUpcomingPayments(propertyId: id)
        async let shares = repository.getPaymentShares(propertyId: id)
        async let members = repository.getCurrentOccupants(propertyId: id)
        async let pastMembers = repository.getPastOccupants(propertyId: id)
        async let incidents = repository.getIncidents(propertyId: id)
        async let rent = repository.getHouseRent(propertyId: id)
        async let rentAmounts = repository.getRentAmounts(propertyId: id)
        async let ownerPaysRent = occupancy.role == .leaseholder
            ? repository.getPropertySummary(id: id).ownerLivesInProperty == true : false
        return try await House(
            occupancy: occupancy,
            // Del vencimiento más lejano al más próximo. El id evita que dos del mismo día cambien de lugar.
            payments: payments.sorted { ($0.dueDate, $0.id) > ($1.dueDate, $1.id) },
            shares: shares,
            members: members,
            pastMembers: pastMembers,
            // Desempata por id: con la misma fecha, el servidor puede devolverlos en otro orden cada vez.
            incidents: incidents.sorted { ($0.createdAt, $0.id) > ($1.createdAt, $1.id) },
            rent: rent,
            rentAmounts: rentAmounts,
            ownerPaysRent: ownerPaysRent
        )
    }
}

// MARK: - Reglas

extension PaymentsViewModel {

    public var isTitular: Bool { house.occupancy?.role == .leaseholder }

    /// Las mismas reglas que `report_payment`, `review_payment` y `settle_share`.
    public func action(for share: SharedPaymentShare) -> ShareAction? {
        let isOwn = share.userId.lowercased() == userId
        switch share.status {
        case .pendiente, .faltaInquilino:
            if isTitular { return isOwn || house.members.contains { share.belongs(to: $0.userId) } ? nil : .settle }
            return isOwn ? .notify : nil
        case .faltaTitular: return isTitular && !isOwn ? .review : nil
        case .validado: return nil
        }
    }

    /// Las mismas reglas que `delete_shared_payment`. La parte del titular nace confirmada, así que no cuenta.
    public func canDelete(_ payment: SharedPayment) -> Bool {
        isTitular && payment.rentMonth == nil && !shares(of: payment).contains {
            $0.userId.lowercased() != userId && ($0.tenantConfirmed || $0.titularConfirmed)
        }
    }

    public func shares(of payment: SharedPayment) -> [SharedPaymentShare] {
        house.shares.filter { $0.sharedPaymentId == payment.id }
    }

    public func ownShare(of payment: SharedPayment) -> SharedPaymentShare? {
        shares(of: payment).first { $0.userId.lowercased() == userId }
    }

    /// Partes que esperan al usuario, primero la que vence antes: el inquilino las paga y el titular las confirma.
    public var sharesToAct: [SharedPaymentShare] {
        let dueDates = Dictionary(house.payments.map { ($0.id, $0.dueDate) }) { first, _ in first }
        func order(_ share: SharedPaymentShare) -> (String, String) { (dueDates[share.sharedPaymentId] ?? "", share.id) }
        return house.shares.filter { [.notify, .review].contains(action(for: $0)) }.sorted { order($0) < order($1) }
    }

    /// Todas las partes del gasto están validadas.
    public func isSettled(_ payment: SharedPayment) -> Bool {
        let parts = shares(of: payment)
        return !parts.isEmpty && parts.allSatisfy { $0.status == .validado }
    }

    /// Primero lo que falta, por vencimiento; luego lo liquidado, del más reciente al más antiguo.
    public func payments(_ filter: PaymentFilter) -> [SharedPayment] {
        // `house.payments` va del vencimiento más lejano al más próximo.
        // El inquilino no ve las rentas que no le tocan, como la que adelantó otra persona.
        let visible = house.payments.filter { isTitular || !$0.isRent || ownShare(of: $0) != nil }
        let settled = visible.filter(isSettled)
        let pending = Array(visible.filter { !isSettled($0) }.reversed())
        return switch filter {
        case .all: pending + settled
        case .pending: pending
        case .settled: settled
        }
    }

    /// Las mismas cifras que Inicio.
    var progress: PaymentProgress {
        house.shares.relevant(to: userId, isTitular: isTitular).progress
    }

    /// Lo que le toca al inquilino. Nil para el titular y para quien llegó después del gasto.
    public func ownAmount(of payment: SharedPayment) -> Double? {
        isTitular ? nil : ownShare(of: payment)?.amount
    }

    /// El titular ve cómo van sus roomies; el inquilino, su parte. Nil si no hay partes que le toquen.
    func status(of payment: SharedPayment) -> BalanceStatus? {
        let parts = shares(of: payment).relevant(to: userId, isTitular: isTitular)
        return parts.isEmpty ? nil : parts.balanceStatus(pastDue: payment.isPastDue ? [payment.id] : [])
    }

    /// Primero los abiertos; en cada grupo, el más reciente antes.
    public var incidents: [Incident] {
        house.incidents.filter { $0.status == .abierto } + house.incidents.filter { $0.status != .abierto }
    }

    public func payment(of share: SharedPaymentShare) -> SharedPayment? {
        house.payments.first { $0.id == share.sharedPaymentId }
    }

    /// Un gasto antiguo puede incluir a alguien que ya se fue.
    public func name(of share: SharedPaymentShare) -> String {
        (house.members + house.pastMembers).first { $0.userId == share.userId }?.displayName ?? ""
    }

    /// Quienes viven en la casa, con el titular incluido, como los cuenta el servidor.
    private var residentCount: Int {
        Set(house.members.map { $0.userId.lowercased() } + [userId].compactMap { $0 }).count
    }

    public var hasTenants: Bool { residentCount > 1 }

    /// `draftTotal` es el valor sin formato de `InputFormat.currency`: dígitos y punto.
    private var draftAmount: Decimal? { Self.amount(draftTotal) }

    private static func amount(_ text: String) -> Decimal? {
        guard text.allSatisfy(\.isASCII) else { return nil }
        return Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))
    }

    public var draftSplit: PaymentSplit? { PaymentSplit(total: draftAmount, people: residentCount) }

    private var trimmedName: String { draftName.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var canCreate: Bool {
        // El servidor cuenta caracteres Unicode, no letras compuestas ni emojis completos.
        !isSubmitting && isTitular && draftSplit != nil && (1...120).contains(trimmedName.unicodeScalars.count)
            && draftDueDate?.isTodayOrLater == true
    }

    /// Cualquiera que viva en la casa puede reportar.
    public var canReport: Bool { house.occupancy != nil }

    private var trimmedDescription: String { draftDescription.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var canCreateIncident: Bool {
        !isSubmitting && canReport && draftCategory != nil
            && (1...150).contains(trimmedName.unicodeScalars.count)
            && (1...1000).contains(trimmedDescription.unicodeScalars.count)
    }

    /// La misma regla que `resolve_incident`: el titular o quien lo reportó, mientras viva en la casa.
    public func canResolve(_ incident: Incident) -> Bool {
        incident.status == .abierto && canReport
            && (isTitular || incident.reportedByUserId.lowercased() == userId)
    }
}

// MARK: - Renta

/// Renta capturada por el titular.
nonisolated struct RentDraft: Equatable {
    let total: Decimal
    let dueDay: Int
    /// Solo quienes tienen monto propio.
    let amounts: [String: Decimal]
    /// Lo que paga cada persona sin monto propio. Nil si todos tienen uno.
    let each: Decimal?
    /// Lo que nadie paga, o negativo si los montos propios pasan del total.
    let unassigned: Decimal
}

extension PaymentsViewModel {

    /// Inquilinos que viven hoy en la casa.
    public var tenants: [HouseOccupant] {
        house.members.filter { $0.userId.lowercased() != house.occupancy?.userId.lowercased() && $0.role != .leaseholder }
    }

    /// Meses de renta que alguien aún no tiene cobrados, hasta 12 adelante, como en `advance_rent`.
    private func openRentMonths(of occupant: HouseOccupant) -> [String] {
        guard let rent = house.rent else { return [] }
        let start = max(rent.firstMonth, "\(occupant.joinedAt.prefix(7))-01")
        return (0...12).map { Date.thisSQLMonth.addingMonths($0) }.filter {
            $0 >= start && !house.isRentIssued($0) && house.rentShares(of: occupant.userId, month: $0).isEmpty
        }
    }

    private func unpaidRentMonths(of userId: String) -> [String] {
        Set(house.payments.compactMap(\.rentMonth)).sorted()
            .filter { house.rentShares(of: userId, month: $0).contains(where: \.isUnpaid) }
    }

    /// Siguiente mes que puede adelantar el inquilino. Nil si antes debe una renta.
    public var nextAdvanceMonth: String? {
        guard !isTitular, let occupancy = house.occupancy, unpaidRentMonths(of: occupancy.userId).isEmpty else { return nil }
        return openRentMonths(of: occupancy).first
    }

    /// La renta que más le importa al inquilino: la que falta, la de este mes o la última.
    public var ownRentShare: SharedPaymentShare? {
        guard !isTitular else { return nil }
        let own = house.payments.filter(\.isRent).reversed().compactMap(ownShare)
        return own.first { $0.status != .validado }
            ?? own.first { payment(of: $0)?.rentMonth == Date.thisSQLMonth } ?? own.last
    }

    /// Quien ya se fue solo aparece si quedó debiendo.
    public var exemptablePeople: [HouseOccupant] {
        guard isTitular, house.rent != nil else { return [] }
        return (tenants + house.pastMembers).filter { !exemptableMonths(of: $0.userId).isEmpty }
    }

    public func exemptableMonths(of userId: String) -> [String] {
        unpaidRentMonths(of: userId) + (tenants.first { $0.userId == userId }.map(openRentMonths) ?? [])
    }

    public var canExempt: Bool {
        guard let draftPersonId, let draftMonth else { return false }
        return exemptableMonths(of: draftPersonId).contains(draftMonth)
    }

    /// Desde cuándo aplica lo capturado: el primer mes que aún no se cobra.
    var draftRentMonth: String? {
        let month = Date.thisSQLMonth
        guard let rent = house.rent else {
            guard let day = Int(draftDueDay), let today = Int(Date.now.sqlDay.suffix(2)) else { return nil }
            return today <= day ? month : month.addingMonths(1)
        }
        let start = max(rent.firstMonth, month)
        return (0...2).map { start.addingMonths($0) }.first { !house.isRentIssued($0) }
    }

    /// Nil mientras falte un dato o no sea válido. Los límites son los de `set_house_rent`.
    var draftRent: RentDraft? {
        guard let total = draftAmount, total > 0, total < 10_000_000_000, total == total.roundedDownToCents,
              let day = Int(draftDueDay), (1...28).contains(day) else { return nil }
        var amounts: [String: Decimal] = [:]
        for tenant in tenants {
            guard let text = draftRentAmounts[tenant.userId], !text.isEmpty else { continue }
            guard let amount = Self.amount(text), amount >= 0, amount == amount.roundedDownToCents else { return nil }
            amounts[tenant.userId] = amount
        }
        let rest = total - amounts.values.reduce(0, +)
        let people = tenants.count - amounts.count + (house.ownerPaysRent ? 1 : 0)
        return RentDraft(
            total: total, dueDay: day, amounts: amounts,
            each: people > 0 && rest >= 0 ? (rest / Decimal(people)).roundedDownToCents : nil,
            unassigned: people > 0 ? min(rest, 0) : rest
        )
    }

    public var canSaveRent: Bool { !isSubmitting && isTitular && draftRent.map { $0.unassigned >= 0 } == true }

    public func startRent() {
        guard isTitular else { return }
        closeSheet()
        draftTotal = house.rent?.total.inputText ?? ""
        draftDueDay = house.rent.map { String($0.dueDay) } ?? "5"
        if let month = draftRentMonth {
            for tenant in tenants {
                // Cero es un monto propio; vacío, parte igual.
                draftRentAmounts[tenant.userId] = house.customRent(of: tenant.userId, month: month).map { $0 == 0 ? "0" : $0.inputText }
            }
        }
        sheet = .rent
    }

    public func startExempt() {
        guard !exemptablePeople.isEmpty else { return }
        closeSheet()
        sheet = .exempt
    }

    public func saveRent() async {
        guard sheet == .rent, canSaveRent, let draft = draftRent, let month = draftRentMonth,
              let propertyId = house.occupancy?.propertyId else { return }
        let people = tenants.map(\.userId)
        await submit("saveRent") { [repository] in
            try await repository.setHouseRent(
                propertyId: propertyId, total: draft.total, dueDay: draft.dueDay, amounts: draft.amounts
            )
        } wasSaved: { house in
            func isSame(_ saved: Double?, _ sent: Decimal?) -> Bool {
                guard let saved, let sent else { return saved == nil && sent == nil }
                return abs(saved - NSDecimalNumber(decimal: sent).doubleValue) < 0.005
            }
            return isSame(house.rent?.total, draft.total) && house.rent?.dueDay == draft.dueDay
                && people.allSatisfy { isSame(house.customRent(of: $0, month: month), draft.amounts[$0]) }
        }
    }

    /// Crea la parte del mes y abre la hoja de siempre para avisarla.
    public func advanceRent() async {
        guard sheet == nil, let month = nextAdvanceMonth, let occupancy = house.occupancy else { return }
        await submit("advanceRent") { [repository] in
            try await repository.advanceRent(propertyId: occupancy.propertyId, month: month)
        } wasSaved: { house in
            !house.rentShares(of: occupancy.userId, month: month).isEmpty
        }
        guard sheet == nil, let share = house.rentShares(of: occupancy.userId, month: month).first(where: \.isUnpaid) else { return }
        open(share)
    }

    public func exemptRent() async {
        guard sheet == .exempt, canExempt, let person = draftPersonId, let month = draftMonth,
              let propertyId = house.occupancy?.propertyId else { return }
        await submit("exemptRent") { [repository] in
            try await repository.exemptRent(propertyId: propertyId, userId: person, month: month)
        } wasSaved: { house in
            house.rentShares(of: person, month: month).contains(where: \.isExempt)
        }
    }

    public func settleShare() async {
        guard case .settle(let share) = sheet else { return }
        await submit("settleShare") { [repository] in
            try await repository.settleShare(id: share.id)
        } wasSaved: { house in
            house.shares.contains { $0.id == share.id && $0.status == .validado }
        }
    }
}

// MARK: - Hojas

extension PaymentsViewModel {

    public func startPayment() {
        guard isTitular else { return }
        closeSheet()
        sheet = .create(id: UUID().uuidString.lowercased())
    }

    public func startIncident() {
        guard canReport else { return }
        closeSheet()
        sheet = .incident(id: UUID().uuidString.lowercased())
    }

    public func startResolve(_ incident: Incident) {
        guard canResolve(incident) else { return }
        closeSheet()
        sheet = .resolve(incident)
    }

    public func open(_ share: SharedPaymentShare) {
        guard let action = action(for: share) else { return }
        closeSheet()
        switch action {
        case .notify:
            sheet = .notify(share)
        case .review:
            sheet = .review(share)
            Task { await loadReviewedReceipt() }
        case .settle:
            sheet = .settle(share)
        }
    }

    public func closeSheet() {
        sheet = nil
        sheetErrorMessage = nil
        draftName = ""
        draftTotal = ""
        draftDueDate = nil
        draftCategory = nil
        draftDescription = ""
        draftDueDay = ""
        draftRentAmounts = [:]
        draftPersonId = nil
        draftMonth = nil
        reviewedReceipt = .none
        removeReceipt()
    }

    public func removeReceipt() {
        receiptRevision += 1
        receipt = nil
        receiptPath = nil
        isReceiptUploaded = false
        isLoadingReceipt = false
    }

    public func pickReceipt(_ item: PhotosPickerItem) async {
        await attachReceipt { try await item.loadTransferable(type: Data.self) }
    }

    /// Prepara la foto fuera del hilo principal. Si la hoja se cerró mientras tanto, se descarta.
    func attachReceipt(_ read: () async throws -> Data?) async {
        guard case .notify(let share) = sheet, let userId, !isSubmitting else { return }
        removeReceipt()
        let revision = receiptRevision
        isLoadingReceipt = true
        sheetErrorMessage = nil
        do {
            guard let data = try await read() else { throw ListingPhotoConverter.UnreadableImage() }
            let jpeg = try await Task.detached(priority: .userInitiated) { try ListingPhotoConverter.jpeg(from: data) }.value
            guard revision == receiptRevision else { return }
            receipt = jpeg
            receiptPath = PaymentReceiptRepositoryImpl.newPath(userId: userId, shareId: share.id)
        } catch {
            e("PaymentsViewModel -> attachReceipt", error: error)
            guard revision == receiptRevision else { return }
            sheetErrorMessage = L10n.string("payments.receipt.read_error")
        }
        isLoadingReceipt = false
    }

    /// Pide un enlace temporal nuevo: el anterior pudo vencer.
    public func loadReviewedReceipt() async {
        guard case .review(let share) = sheet, let path = share.evidenceUrl else { return }
        receiptRevision += 1
        let revision = receiptRevision
        reviewedReceipt = .loading
        do {
            let url = try await receipts.viewUrl(path: path)
            guard revision == receiptRevision else { return }
            reviewedReceipt = .loaded(url)
        } catch {
            e("PaymentsViewModel -> loadReviewedReceipt", error: error)
            guard revision == receiptRevision else { return }
            reviewedReceipt = .failed
        }
    }
}

// MARK: - Envíos

extension PaymentsViewModel {

    public func createPayment() async {
        guard case .create(let id) = sheet, canCreate,
              let total = draftAmount, let dueDate = draftDueDate?.sqlDay, let propertyId = house.occupancy?.propertyId else { return }
        let name = trimmedName
        await submit("createPayment") { [repository] in
            try await repository.createSharedPayment(id: id, propertyId: propertyId, name: name, total: total, dueDate: dueDate)
        } wasSaved: { house in
            // Solo el id no basta: tras una respuesta perdida se pudo editar el formulario.
            house.payments.contains {
                $0.id.lowercased() == id && $0.name == name && $0.dueDate == dueDate
                    && abs($0.totalAmount - NSDecimalNumber(decimal: total).doubleValue) < 0.005
            }
        }
    }

    public func reportPayment() async {
        guard case .notify(let share) = sheet, !isLoadingReceipt else { return }
        await submit("reportPayment") { [repository, receipts, receipt, receiptPath, userId] in
            if let receipt, let receiptPath, !isReceiptUploaded {
                try await receipts.upload(receipt, path: receiptPath)
                // Otra cuenta entró mientras se subía: no se avisa en su nombre.
                guard userId == self.userId else { throw CancellationError() }
                // La hoja pudo cerrarse, o ya tiene otra foto.
                if receiptPath == self.receiptPath { isReceiptUploaded = true }
            }
            try await repository.reportPayment(shareId: share.id, evidencePath: receiptPath)
        } wasSaved: { house in
            house.shares.contains { $0.id == share.id && $0.tenantConfirmed }
        }
    }

    public func reviewPayment(accept: Bool) async {
        guard case .review(let share) = sheet else { return }
        await submit("reviewPayment") { [repository] in
            try await repository.reviewPayment(shareId: share.id, accept: accept)
        } wasSaved: { house in
            house.shares.contains { $0.id == share.id && (accept ? $0.titularConfirmed : !$0.tenantConfirmed) }
        }
    }

    public func deletePayment(_ payment: SharedPayment) async {
        guard canDelete(payment) else { return }
        await submit("deletePayment") { [repository] in
            try await repository.deleteSharedPayment(id: payment.id)
        } wasSaved: { house in
            !house.payments.contains { $0.id == payment.id }
        }
    }

    public func createIncident() async {
        guard case .incident(let id) = sheet, canCreateIncident,
              let category = draftCategory, let propertyId = house.occupancy?.propertyId else { return }
        let title = trimmedName
        let description = trimmedDescription
        await submit("createIncident") { [repository] in
            try await repository.createIncident(
                id: id, propertyId: propertyId, title: title, category: category, description: description
            )
        } wasSaved: { house in
            // Solo el id no basta: tras una respuesta perdida se pudo editar el formulario.
            house.incidents.contains {
                $0.id.lowercased() == id && $0.title == title && $0.category == category && $0.description == description
            }
        }
    }

    public func resolve(_ incident: Incident) async {
        guard canResolve(incident) else { return }
        await submit("resolveIncident") { [repository] in
            try await repository.resolveIncident(id: incident.id)
        } wasSaved: { house in
            house.incidents.contains { $0.id == incident.id && $0.status == .resuelto }
        }
    }

    /// Un solo envío a la vez. Siempre recarga: si falló, pudo guardarse aunque se perdiera la respuesta.
    private func submit(
        _ name: String,
        operation: () async throws -> Void,
        wasSaved: (House) -> Bool
    ) async {
        guard !isSubmitting else { return }
        submitRevision += 1
        let revision = submitRevision
        let sheetId = sheet?.id
        isSubmitting = true
        sheetErrorMessage = nil

        var failure: String?
        do {
            try await operation()
        } catch {
            e("PaymentsViewModel -> \(name)", error: error)
            failure = (error as? PaymentError)?.errorDescription ?? (error as? IncidentError)?.errorDescription
                ?? PaymentError.generic.errorDescription
        }
        guard revision == submitRevision else { return }
        let loaded = await load()
        guard revision == submitRevision else { return }
        isSubmitting = false

        // Si la hoja se cerró mientras tanto, el error va a la pestaña.
        let isSheetOpen = sheetId != nil && sheet?.id == sheetId
        if let failure, loaded.map(wasSaved) != true {
            if isSheetOpen {
                sheetErrorMessage = failure
            } else {
                errorMessage = failure
            }
        } else if isSheetOpen {
            closeSheet()
        }
    }
}

#if DEBUG
extension PaymentsViewModel {
    /// Datos de ejemplo para `#Preview`. Con `role` nil aún no se ha leído nada.
    static func preview(
        _ role: OccupantRoleEnum?,
        section: PaymentsDestination = .services,
        isEmpty: Bool = false,
        loadFailed: Bool = false
    ) -> PaymentsViewModel {
        let vm = PaymentsViewModel()
        vm.sessionTaskHolder.cancel()
        vm.section = section
        vm.loadFailed = loadFailed
        // Evita que la pestaña lea del servidor al aparecer.
        vm.isLoading = !loadFailed
        guard let role else { return vm }

        func occupant(_ id: String, _ name: String, _ role: OccupantRoleEnum = .tenant) -> HouseOccupant {
            HouseOccupant(id: id, propertyId: "p", userId: id, role: role, user: OccupantUser(name: name))
        }
        func share(_ payment: String, _ user: String, _ amount: Double, _ status: PaymentShareStatusEnum) -> SharedPaymentShare {
            SharedPaymentShare(
                id: payment + user, sharedPaymentId: payment, userId: user, amount: amount,
                status: status, titularConfirmedAt: status == .validado ? Date.now.ISO8601Format() : nil
            )
        }
        let members = [occupant("l", "Mariana", .leaseholder), occupant("t", "Diego"), occupant("x", "Ana")]
        vm.userId = role == .leaseholder ? "l" : "t"
        vm.house.occupancy = members.first { $0.role == role }
        vm.house.members = members
        vm.hasLoaded = true
        guard !isEmpty else { return vm }

        let day = 86_400.0
        vm.house.payments = [
            SharedPayment(id: "agua", name: "Agua", totalAmount: 320, dueDate: Date.now.addingTimeInterval(day * 9).sqlDay),
            SharedPayment(id: "internet", name: "Internet", totalAmount: 600, dueDate: Date.now.sqlDay),
            SharedPayment(id: "renta", name: "Renta", totalAmount: 6200, dueDate: Date.now.addingTimeInterval(-day * 9).sqlDay, rentMonth: Date.thisSQLMonth, rentIssued: true),
            SharedPayment(id: "gas", name: "Gas", totalAmount: 300, dueDate: Date.now.addingTimeInterval(-day * 20).sqlDay)
        ]
        vm.house.shares = [
            share("internet", "l", 200, .validado), share("internet", "t", 200, .pendiente), share("internet", "x", 200, .faltaTitular),
            share("renta", "l", 3100, .validado), share("renta", "t", 3100, .faltaInquilino), share("renta", "x", 0, .validado), share("renta", "ex", 900, .pendiente),
            share("gas", "l", 150, .validado), share("gas", "t", 150, .validado)
        ]
        vm.house.shares[5].exemptedAt = Date.now.ISO8601Format()
        vm.house.pastMembers = [occupant("ex", "Lucía")]
        vm.house.rent = HouseRent(propertyId: "p", total: 6200, dueDay: 5, firstMonth: Date.thisSQLMonth)
        vm.house.ownerPaysRent = true
        vm.house.incidents = [
            Incident(id: "1", reportedByUserId: "t", title: "Fuga en la cocina", category: .mantenimiento, description: "Gotea la llave del fregadero.", createdAt: Date.now.ISO8601Format()),
            Incident(id: "2", reportedByUserId: "x", title: "Multa por ruido", category: .multa, description: "Llegó una multa del edificio.", status: .resuelto, paymentMode: .unico, amount: 850, dueDate: Date.now.sqlDay, createdAt: Date.now.ISO8601Format())
        ]
        return vm
    }
}
#endif
