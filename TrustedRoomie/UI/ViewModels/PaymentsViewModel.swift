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
}

/// Hoja abierta en la pestaña de pagos.
public enum PaymentSheet: Identifiable, Hashable, Sendable {
    /// El id es el del gasto nuevo: se conserva al reintentar para no duplicarlo.
    case create(id: String)
    case notify(SharedPaymentShare)
    case review(SharedPaymentShare)
    /// El id es el del incidente nuevo: se conserva al reintentar para no duplicarlo.
    case incident(id: String)

    public var id: String {
        switch self {
        case .create(let id): "create_\(id)"
        case .notify(let share): "notify_\(share.id)"
        case .review(let share): "review_\(share.id)"
        case .incident(let id): "incident_\(id)"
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
    public var draftDueDate = Date.now
    public var draftCategory: IncidentCategoryEnum?
    public var draftDescription = ""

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
        return try await House(
            occupancy: occupancy,
            // Del vencimiento más lejano al más próximo. El id evita que dos del mismo día cambien de lugar.
            payments: payments.sorted { ($0.dueDate, $0.id) > ($1.dueDate, $1.id) },
            shares: shares,
            members: members,
            pastMembers: pastMembers,
            incidents: incidents.sorted { $0.createdAt > $1.createdAt }
        )
    }
}

// MARK: - Reglas

extension PaymentsViewModel {

    public var isTitular: Bool { house.occupancy?.role == .leaseholder }

    /// Las mismas reglas que `report_payment` y `review_payment`.
    public func action(for share: SharedPaymentShare) -> ShareAction? {
        let isOwn = share.userId.lowercased() == userId
        switch share.status {
        case .pendiente, .faltaInquilino: return !isTitular && isOwn ? .notify : nil
        case .faltaTitular: return isTitular && !isOwn ? .review : nil
        case .validado: return nil
        }
    }

    public func shares(of payment: SharedPayment) -> [SharedPaymentShare] {
        house.shares.filter { $0.sharedPaymentId == payment.id }
    }

    public func ownShare(of payment: SharedPayment) -> SharedPaymentShare? {
        shares(of: payment).first { $0.userId.lowercased() == userId }
    }

    /// Avisos que esperan la confirmación del titular.
    public var sharesToReview: [SharedPaymentShare] {
        house.shares.filter { action(for: $0) == .review }
    }

    /// Para el inquilino un gasto está al día cuando lo está su parte; para el titular, cuando lo están todas.
    public func payments(_ filter: PaymentFilter) -> [SharedPayment] {
        guard filter != .all else { return house.payments }
        return house.payments.filter { payment in
            let own = isTitular ? nil : ownShare(of: payment)
            let parts = own.map { [$0] } ?? shares(of: payment)
            let isSettled = !parts.isEmpty && parts.allSatisfy { $0.status == .validado }
            return isSettled == (filter == .settled)
        }
    }

    var summary: PaymentSummary {
        PaymentSummary(payments: house.payments, shares: house.shares, userId: userId, isTitular: isTitular)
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
    private var draftAmount: Decimal? {
        guard draftTotal.allSatisfy(\.isASCII) else { return nil }
        return Decimal(string: draftTotal, locale: Locale(identifier: "en_US_POSIX"))
    }

    public var draftSplit: PaymentSplit? { PaymentSplit(total: draftAmount, people: residentCount) }

    private var trimmedName: String { draftName.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var canCreate: Bool {
        // El servidor cuenta caracteres Unicode, no letras compuestas ni emojis completos.
        !isSubmitting && isTitular && draftSplit != nil && (1...120).contains(trimmedName.unicodeScalars.count)
            && draftDueDate.sqlDay >= Date.now.sqlDay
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

    public func open(_ share: SharedPaymentShare) {
        guard let action = action(for: share) else { return }
        closeSheet()
        switch action {
        case .notify:
            sheet = .notify(share)
        case .review:
            sheet = .review(share)
            Task { await loadReviewedReceipt() }
        }
    }

    public func closeSheet() {
        sheet = nil
        sheetErrorMessage = nil
        draftName = ""
        draftTotal = ""
        draftDueDate = .now
        draftCategory = nil
        draftDescription = ""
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
              let total = draftAmount, let propertyId = house.occupancy?.propertyId else { return }
        let name = trimmedName
        let dueDate = draftDueDate.sqlDay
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

        // Resolver un incidente no usa hoja: su error va a la pestaña.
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
