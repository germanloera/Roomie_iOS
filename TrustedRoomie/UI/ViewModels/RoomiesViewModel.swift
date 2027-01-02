//
//  RoomiesViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Lo que el usuario puede hacer con una solicitud de salida.
public enum ExitAction: Hashable, Sendable {
    case accept, reject, cancel, complete
}

/// Estado de la tab Roomies, compartido con las pantallas de solicitar salida y dejar reseña.
@Observable
@MainActor
public final class RoomiesViewModel {

    // MARK: - Estado de la tab

    public private(set) var occupancy: HouseOccupant?
    public private(set) var property: PropertySummary?
    public private(set) var members: [HouseOccupant] = []
    public private(set) var history: [HouseOccupant] = []
    /// Números compartidos en la casa, incluidos los del propio usuario; nil mientras no se hayan podido leer.
    public private(set) var contacts: [HouseContact]?
    /// Salidas sin finalizar: el titular ve las de su casa; el inquilino, la suya.
    public private(set) var exitRequests: [ExitRequest] = []
    public private(set) var paymentShares: [SharedPaymentShare] = []
    /// Primero las pendientes. Solo las lee el titular; nil mientras no se hayan podido leer.
    public private(set) var invitations: [Invitation]?
    public private(set) var writtenReviews: [Review] = []
    /// Casas donde vive o vivió como inquilino. No dependen de la ocupación vigente.
    public private(set) var residences: [Residence] = []
    public private(set) var isLoading = false
    /// Indica si ya se consultó la ocupación del usuario actual sin error.
    public private(set) var hasLoadedOccupancy = false
    /// Falló la última carga. Lo que ya se había leído se conserva.
    public private(set) var loadFailed = false
    /// Error de una acción sobre una salida.
    public var errorMessage: String?

    // MARK: - Formularios

    public private(set) var selectedRoomie: HouseOccupant?
    public var leaveReason: LeaveReason?
    public var leaveComment = ""
    /// Solo la envía el titular, que es quien define la fecha.
    public var leaveDate: Date?
    public private(set) var reviewTarget: ReviewTarget?
    public var reviewStars = 0
    public var reviewComment = ""
    public private(set) var isSubmitting = false
    public var formErrorMessage: String?

    // MARK: - Dependencias

    private let repository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    private let sessionManager: UserSessionManager
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    @ObservationIgnored private var userId: String?
    /// Identifica la carga vigente; las respuestas de cargas anteriores se descartan.
    @ObservationIgnored private var loadRevision = 0

    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        sessionManager: UserSessionManager? = nil
    ) {
        self.repository = supabaseRepository
        self.authRepository = authRepository
        self.sessionManager = sessionManager ?? .shared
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

    private func applySession(_ session: UserSession) {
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
        case .loading:
            break
        }
    }

    private func clear() {
        loadRevision += 1
        userId = nil
        occupancy = nil
        hasLoadedOccupancy = false
        isLoading = false
        loadFailed = false
        errorMessage = nil
        clearHouse()
        writtenReviews = []
        residences = []
        selectRoomie(nil)
        selectReview(nil)
    }

    private func clearHouse() {
        property = nil
        members = []
        history = []
        contacts = nil
        exitRequests = []
        paymentShares = []
        invitations = nil
    }
}

// MARK: - Carga

extension RoomiesViewModel {

    /// Consulta la ocupación del usuario y después cada sección por separado.
    public func refresh() async {
        guard let userId else { return }
        loadRevision += 1
        let revision = loadRevision
        isLoading = true

        do {
            let current = try await repository.getUserOccupancy(userId: userId)
            guard revision == loadRevision else { return }
            if current?.propertyId != occupancy?.propertyId { clearHouse() }
            occupancy = current
            hasLoadedOccupancy = true
        } catch {
            guard revision == loadRevision else { return }
            e("RoomiesViewModel -> getUserOccupancy", error: error)
            loadFailed = true
            isLoading = false
            return
        }

        let loaded: [Bool]
        if let propertyId = occupancy?.propertyId {
            let repository = self.repository
            async let property = load("getPropertySummary", revision) {
                try await repository.getPropertySummary(id: propertyId)
            } apply: { self.property = $0 }
            async let members = load("getCurrentOccupants", revision) {
                try await repository.getCurrentOccupants(propertyId: propertyId)
            } apply: { self.members = $0 }
            async let history = load("getPastOccupants", revision) {
                try await repository.getPastOccupants(propertyId: propertyId)
            } apply: { self.history = $0 }
            async let contacts = load("getHouseContacts", revision) {
                try await repository.getHouseContacts(propertyId: propertyId)
            } apply: { self.contacts = $0 }
            async let exits = load("getOpenExitRequests", revision) {
                try await repository.getOpenExitRequests(propertyId: propertyId)
            } apply: { self.exitRequests = $0 }
            async let shares = load("getPaymentShares", revision) {
                try await repository.getPaymentShares(propertyId: propertyId)
            } apply: { self.paymentShares = $0 }
            async let invitations = loadInvitations(propertyId, revision)
            async let residences = refreshResidences()
            loaded = await [property, members, history, contacts, exits, shares, invitations, residences]
        } else {
            await refreshRoleIfMovedOut()
            loaded = [await refreshResidences()]
        }

        guard revision == loadRevision else { return }
        loadFailed = loaded.contains(false)
        isLoading = false
    }

    private func loadInvitations(_ propertyId: String, _ revision: Int) async -> Bool {
        guard isTitular else { return true }
        return await load("getPropertyInvitations", revision) { [repository] in
            try await repository.getPropertyInvitations(propertyId: propertyId)
        } apply: { all in
            self.invitations = all.filter { $0.status == .pendiente } + all.filter { $0.status != .pendiente }
        }
    }

    /// Lo que se puede reseñar y lo ya reseñado; también lo usa el perfil.
    /// Devuelve `false` si algo no se pudo leer.
    @discardableResult
    public func refreshResidences() async -> Bool {
        guard let userId else { return true }
        let revision = loadRevision
        let repository = self.repository
        async let residences = load("getResidences", revision) {
            try await repository.getResidences()
        } apply: { self.residences = $0 }
        async let reviews = load("getReviewsWritten", revision) {
            try await repository.getReviewsWritten(authorUserId: userId)
        } apply: { self.writtenReviews = $0 }
        return await [residences, reviews] == [true, true]
    }

    /// Al finalizar una salida el servidor cambia el rol, quizá porque la confirmó el titular desde su teléfono.
    /// Aquí se vuelve a leer para que desaparezcan las pestañas de la casa.
    private func refreshRoleIfMovedOut() async {
        guard sessionManager.userRole == .tenant else { return }
        do {
            _ = try await authRepository.refreshSessionUser()
        } catch {
            e("RoomiesViewModel -> refreshRoleIfMovedOut", error: error)
        }
    }

    /// Carga una sección. Si falla, devuelve `false`, conserva lo que hubiera y no afecta a las demás.
    private func load<T: Sendable>(
        _ name: String,
        _ revision: Int,
        fetch: @Sendable () async throws -> T,
        apply: @MainActor (T) -> Void
    ) async -> Bool {
        do {
            let value = try await fetch()
            if revision == loadRevision { apply(value) }
            return true
        } catch {
            e("RoomiesViewModel -> \(name)", error: error)
            return false
        }
    }
}

// MARK: - Reglas de la lista

extension RoomiesViewModel {

    public var isTitular: Bool { occupancy?.role == .leaseholder }

    public var pendingInvitationsCount: Int { invitations?.count { $0.status == .pendiente } ?? 0 }

    /// Los demás integrantes que comparten algún número.
    public var sharedContacts: [(member: HouseOccupant, contact: HouseContact)] {
        members.filter { !isCurrentUser($0) }.compactMap { member in
            contacts?
                .first { $0.userId.lowercased() == member.userId.lowercased() }
                .flatMap { $0.phone == nil && $0.emergencyContacts.isEmpty ? nil : (member, $0) }
        }
    }

    public var sharesOwnContacts: Bool { contacts?.contains { $0.userId.lowercased() == userId } ?? false }

    private func isCurrentUser(_ occupant: HouseOccupant) -> Bool {
        occupant.userId.lowercased() == userId
    }

    /// Fila propia de un inquilino sin otra salida abierta.
    public func canRequestOwnExit(_ occupant: HouseOccupant) -> Bool {
        isCurrentUser(occupant) && canStartExit(occupant)
    }

    /// El titular puede iniciar la salida de cualquier inquilino sin otra salida abierta.
    public func canProposeExit(_ occupant: HouseOccupant) -> Bool {
        isTitular && !isCurrentUser(occupant) && canStartExit(occupant)
    }

    /// No depende del estado de la ocupación: pudo quedar en `salida_propuesta` sin solicitud.
    private func canStartExit(_ occupant: HouseOccupant) -> Bool {
        occupant.role != .leaseholder && !exitRequests.contains { $0.tenantUserId == occupant.userId }
    }

    /// Las mismas reglas que `respond_exit` y `complete_exit`. `today` es `yyyy-MM-dd`.
    public func exitActions(for request: ExitRequest, today: String = Date.now.sqlDay) -> [ExitAction] {
        guard isTitular || request.tenantUserId.lowercased() == userId else { return [] }
        switch request.status {
        case .pendiente:
            if (request.initiatedBy == .titular) == isTitular { return [.cancel] }
            // Una versión anterior dejaba al titular iniciar sin fecha: así no se puede aceptar.
            if !isTitular && request.proposedDate == nil { return [.reject] }
            return [.accept, .reject]
        case .acordada:
            guard request.confirmedAt == nil, let date = request.proposedDate, date <= today else { return [] }
            return [.complete]
        case .cancelada:
            return []
        }
    }

    /// Lo que no ha avisado quien sale. No impide la salida, pero después ya no puede avisarlo.
    public func debt(for request: ExitRequest) -> Double {
        paymentShares.filter { $0.belongs(to: request.tenantUserId) && $0.isUnpaid }.cents / 100
    }

    public func reviewTarget(for occupant: HouseOccupant) -> ReviewTarget {
        ReviewTarget(propertyId: occupant.propertyId, type: .inquilino, userId: occupant.userId, name: occupant.displayName)
    }

    public func hasReviewed(_ target: ReviewTarget) -> Bool {
        Self.contains(writtenReviews, target)
    }

    private static func contains(_ reviews: [Review], _ target: ReviewTarget) -> Bool {
        reviews.contains {
            $0.propertyId == target.propertyId && $0.targetType == target.type
                && (target.type == .lugar || $0.targetUserId == target.userId)
        }
    }
}

// MARK: - Formularios

extension RoomiesViewModel {

    /// Prepara la reseña en blanco.
    public func selectReview(_ target: ReviewTarget?) {
        reviewTarget = target
        reviewStars = 0
        reviewComment = ""
        formErrorMessage = nil
    }

    /// Prepara la salida en blanco para el roomie elegido.
    public func selectRoomie(_ occupant: HouseOccupant?) {
        selectedRoomie = occupant
        leaveReason = nil
        leaveComment = ""
        leaveDate = nil
        formErrorMessage = nil
    }

    public var canSubmitLeave: Bool {
        !isSubmitting && selectedRoomie != nil && leaveReason != nil
            && (!isTitular || leaveDate?.isTodayOrLater == true)
    }

    public var canSubmitReview: Bool {
        !isSubmitting && reviewTarget != nil && (1...5).contains(reviewStars) && !trimmedReviewComment.isEmpty
    }

    private var trimmedReviewComment: String {
        reviewComment.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Pide la salida. Devuelve `true` solo si quedó guardada.
    public func submitLeave() async -> Bool {
        guard canSubmitLeave, let roomie = selectedRoomie, let reason = leaveReason else { return false }
        let reasonText = reason.text(comment: leaveComment)
        let date = isTitular ? leaveDate?.sqlDay : nil
        return await submit("submitLeave") { [repository] in
            try await Self.exitCall {
                try await repository.requestExit(occupantId: roomie.id, reason: reasonText, exitDate: date)
            }
        }
    }

    /// Responde, cancela o finaliza una salida. `date` solo se usa cuando acepta el titular.
    public func perform(_ action: ExitAction, on request: ExitRequest, date: Date?) async {
        guard !isSubmitting, exitActions(for: request).contains(action) else { return }
        let sendsDate = action == .accept && isTitular
        guard !sendsDate || date?.isTodayOrLater == true else { return }
        let exitDate = sendsDate ? date?.sqlDay : nil
        let saved = await submit("perform \(action)") { [repository] in
            try await Self.exitCall {
                switch action {
                case .accept, .reject, .cancel:
                    try await repository.respondExit(id: request.id, accept: action == .accept, exitDate: exitDate)
                case .complete:
                    try await repository.completeExit(id: request.id)
                }
            }
        }
        guard !saved else { return }
        // Aquí no hay formulario: el error se muestra en la tab.
        errorMessage = formErrorMessage
        formErrorMessage = nil
    }

    /// Los errores que no son del servidor de salidas, como la red, llevan un texto general.
    private static func exitCall(_ operation: () async throws -> Void) async throws {
        do {
            try await operation()
        } catch let error as ExitError {
            throw error
        } catch {
            e("RoomiesViewModel -> exitCall", error: error)
            throw ExitError.generic
        }
    }

    /// Guarda la reseña. Devuelve `true` solo si quedó guardada.
    public func submitReview() async -> Bool {
        guard canSubmitReview, let target = reviewTarget, let userId else { return false }
        let review = NewReview(
            target: target,
            authorUserId: userId,
            stars: reviewStars,
            comment: trimmedReviewComment
        )
        return await submit("submitReview") { [repository] in
            let written = try await repository.getReviewsWritten(authorUserId: userId)
            guard !Self.contains(written, target) else { throw RoomiesError.alreadyReviewed }
            try await repository.createReview(review)
        }
    }

    /// Bloquea el envío mientras guarda y refresca la tab al terminar, también si falló:
    /// el cambio pudo guardarse aunque se perdiera la respuesta.
    private func submit(_ name: String, operation: () async throws -> Void) async -> Bool {
        isSubmitting = true
        formErrorMessage = nil
        defer { isSubmitting = false }

        var saved = false
        do {
            try await operation()
            saved = true
        } catch {
            e("RoomiesViewModel -> \(name)", error: error)
            formErrorMessage = error.localizedDescription
        }
        await refresh()
        return saved
    }
}

#if DEBUG
extension RoomiesViewModel {
    /// Estado fijo para `#Preview`: no observa la sesión ni consulta el servidor. Sin rol, aún no se ha leído nada.
    static func preview(
        _ role: OccupantRoleEnum?,
        invitations: [Invitation]? = InvitationStatusEnum.allCases.map {
            Invitation(id: $0.rawValue, proposedMoveInDate: "2027-01-15", status: $0, users: User(name: "Luis"))
        },
        loadFailed: Bool = false
    ) -> RoomiesViewModel {
        let vm = RoomiesViewModel()
        vm.sessionTaskHolder.cancel()
        vm.loadFailed = loadFailed
        guard let role else { return vm }

        func occupant(_ id: String, _ name: String, _ role: OccupantRoleEnum = .tenant) -> HouseOccupant {
            HouseOccupant(
                id: id, propertyId: "p", userId: id, role: role,
                joinedAt: "2026-09-01", user: OccupantUser(name: name)
            )
        }
        vm.members = [occupant("l", "Mariana", .leaseholder), occupant("t", "Diego"), occupant("x", "Ana")]
        vm.occupancy = vm.members.first { $0.role == role }
        vm.userId = vm.occupancy?.userId
        vm.hasLoadedOccupancy = true
        vm.property = PropertySummary(id: "p", name: "Habitación amueblada en Plutarco Elías Calles", zone: "Centro", city: "")
        vm.history = [occupant("h", "Lucía")]
        vm.contacts = [
            HouseContact(userId: "l", phone: "5512345678"),
            HouseContact(userId: "x", emergencyContacts: [
                EmergencyContact(name: "Luis Ruiz", relation: "Hermano", phone: "5587654321")
            ])
        ]
        vm.invitations = role == .leaseholder ? invitations : nil
        if role == .leaseholder {
            vm.exitRequests = [ExitRequest(id: "e", tenantUserId: "x", reason: "Trabajo")]
            vm.paymentShares = [SharedPaymentShare(id: "s", userId: "x", amount: 3100)]
        }
        return vm
    }
}
#endif
