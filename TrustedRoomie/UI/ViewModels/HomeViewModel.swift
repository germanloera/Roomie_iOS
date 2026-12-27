//
//  HomeViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/27/26.
//

import Foundation
import Observation

/// Estado del Home tab.
public struct HomeUiState {
    public var user: User?
    public var listing: Listing?
    public var upcomingEvents: [Event] = []
    public var uncompletedTasks: [HouseTask] = []
    public var upcomingPayments: [SharedPayment] = []
    public var incidents: [Incident] = []
    public var invitations: [Invitation] = []
    public var shares: [SharedPaymentShare] = []

    /// Suma de lo que otros pagaron y el titular validó en el mes en curso. La parte del titular no es un cobro.
    var collectedThisMonth: Double {
        guard let userId = user?.id?.lowercased() else { return 0 }
        let collected = shares.filter { share in
            guard share.status == .validado, share.userId.lowercased() != userId,
                  let date = share.titularConfirmedAt?.serverDate else { return false }
            return Calendar.current.isDate(date, equalTo: .now, toGranularity: .month)
        }
        // Se redondea a centavos: una suma de `Double` puede dar 99.99999.
        return (collected.reduce(0) { $0 + $1.amount } * 100).rounded() / 100
    }

    /// Partes que el inquilino ya avisó y el titular aún no valida.
    var pendingConfirmations: Int { shares.count { $0.status == .faltaTitular } }

    /// Gastos con alguna parte sin validar, primero el que vence antes.
    var pendingPayments: [SharedPayment] {
        upcomingPayments.filter { payment in
            let parts = shares.filter { $0.sharedPaymentId == payment.id }
            return parts.isEmpty || parts.contains { $0.status != .validado }
        }
        .sorted { ($0.dueDate, $0.id) < ($1.dueDate, $1.id) }
    }
}

@Observable
@MainActor
public final class HomeViewModel {

    public private(set) var state = HomeUiState()
    public private(set) var isLoading = false
    /// `true` cuando terminó la primera carga del usuario actual, haya tenido éxito o no.
    public private(set) var hasLoaded = false
    public var bottomBarIndex: Int = 0

    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    @ObservationIgnored private let loadTaskHolder = TaskHolder()
    @ObservationIgnored private var currentUserId: String?
    /// Identifica la carga más reciente: las anteriores no pueden tocar el estado ni el loading.
    @ObservationIgnored private var loadGeneration = 0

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
    }
}

// MARK: - Carga de datos

extension HomeViewModel {

    private func loadCurrentListing(userId: String) async {
        let generation = beginLoading()
        defer { endLoading(generation) }

        do {
            let listing = try await supabaseRepository.getLeaseHolderCurrentListing(userId: userId)
            guard generation == loadGeneration else { return }

            state.listing = listing
            if let listing {
                await loadHomeInfo(propertyId: listing.propertyId, listingId: listing.id)
                return
            }

            // Un inquilino no tiene anuncio, y el titular que lo elimina conserva su propiedad.
            let occupancy = try await supabaseRepository.getUserOccupancy(userId: userId)
            guard generation == loadGeneration else { return }
            guard let occupancy else {
                i("HomeViewModel -> el usuario no tiene anuncio ni propiedad")
                state = HomeUiState(user: state.user)
                return
            }
            await loadHomeInfo(propertyId: occupancy.propertyId, listingId: nil)
        } catch {
            logUnlessCancelled("HomeViewModel -> loadCurrentListing", error)
        }
    }

    /// Sin anuncio no se piden invitaciones. Lanza las consultas en paralelo y actualiza el estado una sola vez cuando todas terminan.
    public func loadHomeInfo(propertyId: String, listingId: String?) async {
        let generation = beginLoading()
        defer { endLoading(generation) }

        do {
            async let events = supabaseRepository.getUpcomingEvents(propertyId: propertyId)
            async let tasks = supabaseRepository.getUncompletedTasks(propertyId: propertyId)
            async let payments = supabaseRepository.getUpcomingPayments(propertyId: propertyId)
            async let shares = supabaseRepository.getPaymentShares(propertyId: propertyId)
            async let incidents = supabaseRepository.getIncidents(propertyId: propertyId)
            async let invitations = getInvitations(listingId: listingId)

            let results = try await (events, tasks, payments, incidents, invitations, shares)
            guard generation == loadGeneration else { return }

            var newState = state
            newState.upcomingEvents = results.0
            newState.uncompletedTasks = results.1
            newState.upcomingPayments = results.2
            newState.incidents = results.3
            newState.invitations = results.4
            newState.shares = results.5
            state = newState
        } catch {
            logUnlessCancelled("HomeViewModel -> loadHomeInfo", error)
        }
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

    private func beginLoading() -> Int {
        loadGeneration += 1
        isLoading = true
        return loadGeneration
    }

    private func endLoading(_ generation: Int) {
        guard generation == loadGeneration else { return }
        isLoading = false
        hasLoaded = true
    }

    private func logUnlessCancelled(_ message: String, _ error: Error) {
        if error is CancellationError || (error as? URLError)?.code == .cancelled { return }
        e(message, error: error)
    }
}
