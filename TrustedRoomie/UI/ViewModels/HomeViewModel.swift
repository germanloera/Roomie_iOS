//
//  HomeViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/27/26.
//

import Foundation
import Observation

/// Cómo va un roomie con los gastos de la casa, de lo más urgente a lo menos.
enum BalanceStatus: CaseIterable {
    case overdue, inReview, pending, upToDate
}

/// Lo que debe un roomie y su situación.
struct RoomieBalance: Identifiable {
    let roomie: HouseOccupant
    let owed: Double
    let status: BalanceStatus

    var id: String { roomie.id }
}

/// Estado del Home tab.
public struct HomeUiState {
    public var user: User?
    /// Rol en la casa donde vive, o nil si no tiene ocupación.
    public var occupancyRole: OccupantRoleEnum?
    public var listing: Listing?
    public var upcomingEvents: [Event] = []
    public var uncompletedTasks: [HouseTask] = []
    public var upcomingPayments: [SharedPayment] = []
    public var incidents: [Incident] = []
    public var invitations: [Invitation] = []
    public var shares: [SharedPaymentShare] = []
    /// Quienes viven hoy en la casa.
    public var occupants: [HouseOccupant] = []
}

// MARK: - Reglas

extension HomeUiState {

    /// Manda la ocupación, como en Pagos y Roomies: el perfil puede ser el de reserva, que no trae el rol.
    var isTitular: Bool {
        if let occupancyRole { return occupancyRole == .leaseholder }
        return listing != nil || user?.role != .tenant
    }

    // MARK: Importes

    /// Lo validado este mes.
    var paid: Double { paidCents / 100 }

    /// Todo lo que falta validar, también lo que ya se reportó.
    var pending: Double { pendingCents / 100 }

    /// Parte validada del total, de 0 a 100 y sin redondear hacia arriba.
    var percent: Int {
        let total = paidCents + pendingCents
        return total > 0 ? Int(paidCents * 100 / total) : 0
    }

    private var paidCents: Double {
        Self.cents(relevantShares.filter { share in
            guard share.status == .validado, let date = share.titularConfirmedAt?.serverDate else { return false }
            return Calendar.current.isDate(date, equalTo: .now, toGranularity: .month)
        })
    }

    private var pendingCents: Double {
        Self.cents(relevantShares.filter { $0.status != .validado })
    }

    /// Avisos que el titular tiene por revisar.
    var toConfirm: Int { relevantShares.count { $0.status == .faltaTitular } }

    /// El inquilino tiene algo que reportar; lo que espera al titular ya no depende de él.
    var hasSomethingToPay: Bool { shares.contains { isOwn($0.userId) && $0.isUnpaid } }

    // MARK: Pagos

    /// Gastos sin validar, primero el que vence antes. Al inquilino solo le cuentan los que llevan su parte.
    var pendingPayments: [SharedPayment] {
        upcomingPayments.filter { payment in
            guard isTitular else { return ownShare(of: payment).map { $0.status != .validado } ?? false }
            let parts = shares.filter { $0.sharedPaymentId == payment.id }
            return parts.isEmpty || parts.contains { $0.status != .validado }
        }
        .sorted { ($0.dueDate, $0.id) < ($1.dueDate, $1.id) }
    }

    /// El inquilino ve lo que le toca; el titular, el total del gasto.
    func amountToShow(_ payment: SharedPayment) -> Double {
        isTitular ? payment.totalAmount : ownShare(of: payment)?.amount ?? payment.totalAmount
    }

    /// Lo próximo que le toca pagar al inquilino.
    var nextPayment: SharedPayment? {
        pendingPayments.first { ownShare(of: $0)?.isUnpaid == true }
    }

    /// Gastos vencidos sin pagar: el inquilino, los suyos; el titular, los que deben los demás.
    var overduePayments: [SharedPayment] {
        pendingPayments.filter { payment in
            isPastDue(payment) && relevantShares.contains { $0.sharedPaymentId == payment.id && $0.isUnpaid }
        }
    }

    /// Lo que debe cada roomie del titular, primero quien necesita atención.
    var roomieBalances: [RoomieBalance] {
        let pastDue = Set(upcomingPayments.filter(isPastDue).map(\.id))
        let balances = occupants.filter { !isOwn($0.userId) }.map { roomie in
            let id = roomie.userId.lowercased()
            let open = shares.filter { $0.userId.lowercased() == id && $0.status != .validado }
            let status: BalanceStatus = if open.contains(where: { $0.isUnpaid && pastDue.contains($0.sharedPaymentId) }) {
                .overdue
            } else if open.contains(where: { $0.status == .faltaTitular }) {
                .inReview
            } else {
                open.isEmpty ? .upToDate : .pending
            }
            return RoomieBalance(roomie: roomie, owed: Self.cents(open) / 100, status: status)
        }
        return BalanceStatus.allCases.flatMap { status in balances.filter { $0.status == status } }
    }

    // MARK: Casa

    /// El servidor los entrega del más reciente al más antiguo.
    var openIncidents: [Incident] { incidents.filter { $0.status == .abierto } }

    /// Las respondidas ya no piden nada.
    var pendingInvitations: [Invitation] { invitations.filter { $0.status == .pendiente } }

    /// Primero las propias.
    var tasks: [HouseTask] {
        uncompletedTasks.filter { isOwn($0.assignedToUserId) } + uncompletedTasks.filter { !isOwn($0.assignedToUserId) }
    }

    /// De hoy en adelante, el más próximo primero.
    var nextEvents: [Event] {
        let today = Date.now.sqlDay
        return upcomingEvents
            .filter { $0.eventDate >= today }
            .sorted { ($0.eventDate, $0.eventTime) < ($1.eventDate, $1.eventTime) }
    }

    // MARK: Ayudas

    /// La base guarda los ids en minúsculas y Auth los entrega en mayúsculas.
    func isOwn(_ userId: String) -> Bool { userId.lowercased() == user?.id?.lowercased() }

    /// Las partes propias para el inquilino; las de los demás para el titular, cuya parte no es un cobro.
    private var relevantShares: [SharedPaymentShare] {
        shares.filter { isOwn($0.userId) != isTitular }
    }

    private func ownShare(of payment: SharedPayment) -> SharedPaymentShare? {
        shares.first { $0.sharedPaymentId == payment.id && isOwn($0.userId) }
    }

    /// Lo que vence hoy aún no está vencido.
    private func isPastDue(_ payment: SharedPayment) -> Bool { payment.dueDate < Date.now.sqlDay }

    /// En centavos enteros: una suma de `Double` puede dar 99.99999.
    private static func cents(_ shares: [SharedPaymentShare]) -> Double {
        (shares.reduce(0) { $0 + $1.amount } * 100).rounded()
    }
}

private extension SharedPaymentShare {
    /// Falta que la pague o la reporte quien la debe.
    var isUnpaid: Bool { status == .pendiente || status == .faltaInquilino }
}

@Observable
@MainActor
public final class HomeViewModel {

    public private(set) var state = HomeUiState()
    public private(set) var isLoading = false
    /// `true` cuando ya hay datos del usuario actual. Se conservan aunque falle una recarga.
    public private(set) var hasLoaded = false
    public private(set) var loadFailed = false
    public var errorMessage: String?
    public var bottomBarIndex: Int = 0

    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    @ObservationIgnored private let loadTaskHolder = TaskHolder()
    @ObservationIgnored private var currentUserId: String?
    /// Identifica la carga más reciente: las anteriores no pueden tocar el estado ni el loading.
    @ObservationIgnored private var loadGeneration = 0
    /// Tareas que se están guardando: dos cambios cruzados podrían llegar en desorden.
    @ObservationIgnored private var savingTaskIds: Set<String> = []

    public init(
        bottomBarIndex: Int = 0,
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.supabaseRepository = supabaseRepository
        self.authRepository = authRepository
        self.bottomBarIndex = bottomBarIndex
    }

    public convenience init(
        repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        auth: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.init(bottomBarIndex: 0, supabaseRepository: repository, authRepository: auth)
    }

    deinit {
        sessionTaskHolder.cancel()
        loadTaskHolder.cancel()
    }

    public func setBottomBarIndex(_ index: Int) {
        self.bottomBarIndex = index
    }
}

// MARK: - Sesión

extension HomeViewModel {

    /// Empieza a observar la sesión. Se puede llamar varias veces: solo la primera tiene efecto.
    public func startObservingSession() {
        guard sessionTaskHolder.task == nil else { return }

        let sessions = authRepository.session
        // `self` se toma dentro del bucle: retenerlo fuera impediría que se ejecute `deinit`.
        sessionTaskHolder.task = Task { [weak self] in
            for await session in sessions {
                guard let self, !Task.isCancelled else { break }
                self.handleSession(session)
            }
        }
    }

    private func handleSession(_ session: UserSession) {
        switch session {
        case .authenticated(let userId, _, let userData):
            // Auth entrega el UUID en mayúsculas y la base de datos en minúsculas.
            let normalizedId = userId.lowercased()
            guard normalizedId != currentUserId else {
                state.user = userData
                return
            }

            reset()
            currentUserId = normalizedId
            state.user = userData
            loadTaskHolder.task = Task { [weak self] in
                await self?.loadCurrentListing(userId: normalizedId)
            }
        case .guest, .anonymous:
            reset()
        case .loading, .error:
            break
        }
    }

    private func reset() {
        loadTaskHolder.cancel()
        loadGeneration += 1
        currentUserId = nil
        state = HomeUiState()
        isLoading = false
        hasLoaded = false
        loadFailed = false
        errorMessage = nil
    }
}

// MARK: - Carga de datos

extension HomeViewModel {

    /// La casa es la de la ocupación vigente, igual que en las demás pestañas. El titular que aún no tiene ocupación ve la de su anuncio.
    private func loadCurrentListing(userId: String) async {
        let generation = beginLoading()

        do {
            let occupancy = try await supabaseRepository.getUserOccupancy(userId: userId)
            let listing = if let occupancy {
                try await getListing(of: occupancy)
            } else {
                try await supabaseRepository.getLeaseHolderCurrentListing(userId: userId)
            }

            var loaded = HomeUiState()
            if let propertyId = occupancy?.propertyId ?? listing?.propertyId {
                loaded = try await loadHomeInfo(propertyId: propertyId, listing: listing)
            } else {
                i("HomeViewModel -> el usuario no tiene anuncio ni propiedad")
            }
            guard generation == loadGeneration else { return }
            loaded.user = state.user
            loaded.occupancyRole = occupancy?.role
            state = loaded
            hasLoaded = true
            loadFailed = false
            isLoading = false
        } catch {
            guard generation == loadGeneration else { return }
            isLoading = false
            if error is CancellationError || (error as? URLError)?.code == .cancelled { return }
            e("HomeViewModel -> loadCurrentListing", error: error)
            loadFailed = true
        }
    }

    /// Un inquilino no tiene anuncio, y el titular que lo elimina conserva su propiedad.
    private func getListing(of occupancy: HouseOccupant) async throws -> Listing? {
        guard occupancy.role == .leaseholder,
              let id = try await supabaseRepository.getPropertyListingId(propertyId: occupancy.propertyId) else { return nil }
        return try await supabaseRepository.getListingRow(id: id)
    }

    /// Sin anuncio no se piden invitaciones. Lanza las consultas en paralelo y devuelve todo junto para no mezclar dos cargas.
    private func loadHomeInfo(propertyId: String, listing: Listing?) async throws -> HomeUiState {
        async let events = supabaseRepository.getUpcomingEvents(propertyId: propertyId)
        async let tasks = supabaseRepository.getUncompletedTasks(propertyId: propertyId)
        async let payments = supabaseRepository.getUpcomingPayments(propertyId: propertyId)
        async let shares = supabaseRepository.getPaymentShares(propertyId: propertyId)
        async let incidents = supabaseRepository.getIncidents(propertyId: propertyId)
        async let invitations = getInvitations(listingId: listing?.id)
        async let occupants = supabaseRepository.getCurrentOccupants(propertyId: propertyId)

        return try await HomeUiState(
            listing: listing,
            upcomingEvents: events,
            uncompletedTasks: tasks,
            upcomingPayments: payments,
            incidents: incidents,
            invitations: invitations,
            shares: shares,
            occupants: occupants
        )
    }

    private func getInvitations(listingId: String?) async throws -> [Invitation] {
        guard let listingId, !listingId.isEmpty else { return [] }
        return try await supabaseRepository.getInvitations(listingId: listingId)
    }

    /// Vuelve a buscar el anuncio, que pudo cambiar o eliminarse, y recarga la información.
    public func refresh() async {
        guard let currentUserId else { return }
        await loadCurrentListing(userId: currentUserId)
    }

    /// Marca la tarea al momento y la regresa si no se pudo guardar. Se queda a la vista, para poder desmarcarla.
    public func setDone(_ task: HouseTask, _ done: Bool) async {
        guard let userId = currentUserId, savingTaskIds.insert(task.id).inserted else { return }
        showDone(task.id, done)
        do {
            defer { savingTaskIds.remove(task.id) }
            try await supabaseRepository.setTaskDone(id: task.id, done: done)
        } catch {
            e("HomeViewModel -> setDone", error: error)
            guard userId == currentUserId else { return }
            showDone(task.id, !done)
            errorMessage = L10n.string("payments.error.generic")
            return
        }
        guard userId == currentUserId else { return }
        if isLoading {
            // Esa carga empezó antes de guardar y traería la tarea como estaba.
            await refresh()
        } else {
            // Una carga pudo terminar mientras se guardaba.
            showDone(task.id, done)
        }
    }

    private func showDone(_ id: String, _ done: Bool) {
        guard let index = state.uncompletedTasks.firstIndex(where: { $0.id == id }) else { return }
        state.uncompletedTasks[index].done = done
    }

    private func beginLoading() -> Int {
        loadGeneration += 1
        isLoading = true
        return loadGeneration
    }
}
