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

    var summary: PaymentSummary {
        PaymentSummary(payments: upcomingPayments, shares: shares, userId: user?.id, isTitular: user?.role == .leaseholder)
    }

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

        return try await HomeUiState(
            listing: listing,
            upcomingEvents: events,
            uncompletedTasks: tasks,
            upcomingPayments: payments,
            incidents: incidents,
            invitations: invitations,
            shares: shares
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

    public func setDone(_ task: HouseTask, _ done: Bool) async {
        do {
            try await supabaseRepository.setTaskDone(id: task.id, done: done)
        } catch {
            e("HomeViewModel -> setDone", error: error)
            errorMessage = L10n.string("payments.error.generic")
            return
        }
        await refresh()
    }

    private func beginLoading() -> Int {
        loadGeneration += 1
        isLoading = true
        return loadGeneration
    }
}
