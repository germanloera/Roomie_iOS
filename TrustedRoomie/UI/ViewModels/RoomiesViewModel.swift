//
//  RoomiesViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Estado de la tab Roomies, compartido con las pantallas de solicitar salida y dejar reseña.
@Observable
@MainActor
public final class RoomiesViewModel {

    // MARK: - Estado de la tab

    public private(set) var occupancy: HouseOccupant?
    public private(set) var property: PropertySummary?
    public private(set) var members: [HouseOccupant] = []
    public private(set) var history: [HouseOccupant] = []
    public private(set) var pendingExitRequest: ExitRequest?
    public private(set) var averageStars: Double?
    public private(set) var writtenReviews: [Review] = []
    public private(set) var isLoading = false
    /// Indica si ya se consultó la ocupación del usuario actual sin error.
    public private(set) var hasLoadedOccupancy = false
    public var errorMessage: String?

    // MARK: - Formularios

    public private(set) var selectedRoomie: HouseOccupant?
    public var leaveReason: LeaveReason?
    public var leaveComment = ""
    public var reviewStars = 0
    public var reviewComment = ""
    public private(set) var isSubmitting = false
    public var formErrorMessage: String?

    // MARK: - Dependencias

    private let repository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    @ObservationIgnored private let sessionTaskHolder = TaskHolder()
    @ObservationIgnored private var userId: String?
    /// Identifica la carga vigente; las respuestas de cargas anteriores se descartan.
    @ObservationIgnored private var loadRevision = 0

    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.repository = supabaseRepository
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
        errorMessage = nil
        clearHouse()
        selectRoomie(nil)
    }

    private func clearHouse() {
        property = nil
        members = []
        history = []
        pendingExitRequest = nil
        averageStars = nil
        writtenReviews = []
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
        errorMessage = nil

        do {
            let current = try await repository.getUserOccupancy(userId: userId)
            guard revision == loadRevision else { return }
            if current?.propertyId != occupancy?.propertyId { clearHouse() }
            occupancy = current
            hasLoadedOccupancy = true
        } catch {
            guard revision == loadRevision else { return }
            report(error, in: "getUserOccupancy")
            isLoading = false
            return
        }

        if let propertyId = occupancy?.propertyId {
            let repository = self.repository
            async let property: Void = load("getPropertySummary", revision) {
                try await repository.getPropertySummary(id: propertyId)
            } apply: { self.property = $0 }
            async let members: Void = load("getCurrentOccupants", revision) {
                try await repository.getCurrentOccupants(propertyId: propertyId)
            } apply: { self.members = $0 }
            async let history: Void = load("getPastOccupants", revision) {
                try await repository.getPastOccupants(propertyId: propertyId)
            } apply: { self.history = $0 }
            async let pending: Void = load("getPendingExitRequest", revision) {
                try await repository.getPendingExitRequest(propertyId: propertyId, tenantUserId: userId)
            } apply: { self.pendingExitRequest = $0 }
            async let average: Void = load("getAverageStars", revision) {
                try await repository.getAverageStars(userId: userId)
            } apply: { self.averageStars = $0 }
            async let reviews: Void = load("getReviewsWritten", revision) {
                try await repository.getReviewsWritten(propertyId: propertyId, authorUserId: userId)
            } apply: { self.writtenReviews = $0 }
            _ = await (property, members, history, pending, average, reviews)
        }

        if revision == loadRevision { isLoading = false }
    }

    /// Carga una sección. Si falla, conserva lo que hubiera y no afecta a las demás.
    private func load<T: Sendable>(
        _ name: String,
        _ revision: Int,
        fetch: @Sendable () async throws -> T,
        apply: @MainActor (T) -> Void
    ) async {
        do {
            let value = try await fetch()
            guard revision == loadRevision else { return }
            apply(value)
        } catch {
            guard revision == loadRevision else { return }
            report(error, in: name)
        }
    }

    private func report(_ error: Error, in name: String) {
        e("RoomiesViewModel -> \(name)", error: error)
        errorMessage = error.localizedDescription
    }
}

// MARK: - Reglas de la lista

extension RoomiesViewModel {

    public var isTitular: Bool { occupancy?.role == .leaseholder }

    private func isCurrentUser(_ occupant: HouseOccupant) -> Bool {
        occupant.userId.lowercased() == userId
    }

    /// Fila propia de un inquilino activo que aún no ha solicitado su salida.
    public func canRequestOwnExit(_ occupant: HouseOccupant) -> Bool {
        isCurrentUser(occupant)
            && occupant.role != .leaseholder
            && occupant.status == .activo
            && pendingExitRequest == nil
    }

    /// El titular puede iniciar la salida de cualquier inquilino activo.
    public func canProposeExit(_ occupant: HouseOccupant) -> Bool {
        isTitular && !isCurrentUser(occupant) && occupant.role != .leaseholder && occupant.status == .activo
    }

    public func hasReviewed(_ occupant: HouseOccupant) -> Bool {
        Self.contains(writtenReviews, reviewOf: occupant)
    }

    private static func contains(_ reviews: [Review], reviewOf occupant: HouseOccupant) -> Bool {
        reviews.contains { $0.targetType == .inquilino && $0.targetUserId == occupant.userId }
    }
}

// MARK: - Formularios

extension RoomiesViewModel {

    /// Prepara los formularios en blanco para el roomie elegido.
    public func selectRoomie(_ occupant: HouseOccupant?) {
        selectedRoomie = occupant
        leaveReason = nil
        leaveComment = ""
        reviewStars = 0
        reviewComment = ""
        formErrorMessage = nil
    }

    public var canSubmitLeave: Bool {
        !isSubmitting && selectedRoomie != nil && leaveReason != nil
    }

    public var canSubmitReview: Bool {
        !isSubmitting && selectedRoomie != nil && (1...5).contains(reviewStars) && !trimmedReviewComment.isEmpty
    }

    private var trimmedReviewComment: String {
        reviewComment.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Crea la solicitud de salida y actualiza la ocupación. Devuelve `true` solo si ambas quedaron guardadas.
    public func submitLeave() async -> Bool {
        guard canSubmitLeave, let roomie = selectedRoomie, let reason = leaveReason else { return false }
        let request = NewExitRequest(
            propertyId: roomie.propertyId,
            tenantUserId: roomie.userId,
            initiatedBy: isTitular ? .titular : .inquilino,
            reason: reason.text(comment: leaveComment)
        )
        return await submit("submitLeave") { [repository] in
            // Si un intento anterior creó la solicitud pero falló la ocupación, no se duplica.
            let pending = try await repository.getPendingExitRequest(
                propertyId: roomie.propertyId,
                tenantUserId: roomie.userId
            )
            if pending == nil {
                try await repository.createExitRequest(request)
            }
            try await repository.markOccupantExitProposed(occupantId: roomie.id)
        }
    }

    /// Guarda la reseña del inquilino. Devuelve `true` solo si quedó guardada.
    public func submitReview() async -> Bool {
        guard canSubmitReview, let roomie = selectedRoomie, let userId else { return false }
        let review = NewReview(
            propertyId: roomie.propertyId,
            authorUserId: userId,
            tenantUserId: roomie.userId,
            stars: reviewStars,
            comment: trimmedReviewComment
        )
        return await submit("submitReview") { [repository] in
            let written = try await repository.getReviewsWritten(
                propertyId: roomie.propertyId,
                authorUserId: userId
            )
            guard !Self.contains(written, reviewOf: roomie) else { throw RoomiesError.alreadyReviewed }
            try await repository.createReview(review)
        }
    }

    /// Bloquea el envío mientras guarda y refresca la tab al terminar, también si falló:
    /// la solicitud pudo quedar creada aunque la ocupación no se actualizara.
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
        // El formulario ya muestra su error; evita una segunda alerta en la tab.
        if !saved { errorMessage = nil }
        return saved
    }
}
