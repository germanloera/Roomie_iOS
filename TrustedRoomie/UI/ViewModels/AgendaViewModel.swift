//
//  AgendaViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Eventos y tareas de la casa donde vive el usuario, o de la de su anuncio si aún no tiene ocupación.
@Observable
@MainActor
public final class AgendaViewModel {
    /// Datos de la casa. Se publican juntos para no mezclar dos cargas.
    struct House {
        var propertyId: String?
        var events: [Event] = []
        var completedEvents: [Event] = []
        var tasks: [HouseTask] = []
        var completedTasks: [HouseTask] = []
        var occupants: [HouseOccupant] = []
    }

    private(set) var house = House()
    public private(set) var hasLoaded = false
    public private(set) var loadFailed = false
    public private(set) var isSaving = false
    public var errorMessage: String?

    private let repository: any SupabaseRepositoryProtocol
    @ObservationIgnored private var userId: String?
    /// Identifica la carga vigente; las respuestas de cargas anteriores se descartan.
    @ObservationIgnored private var loadRevision = 0
    /// Tareas que se están guardando: dos cambios cruzados podrían llegar en desorden.
    @ObservationIgnored private var savingTaskIds: Set<String> = []

    public init(repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared) {
        self.repository = repository
    }

    public func load(userId: String?) async {
        // La base guarda el id en minúsculas y Auth lo entrega en mayúsculas.
        guard let userId = userId?.lowercased() else { return }
        self.userId = userId
        loadRevision += 1
        let revision = loadRevision
        do {
            let loaded = try await fetchHouse(userId: userId)
            guard revision == loadRevision else { return }
            house = loaded
            hasLoaded = true
            loadFailed = false
        } catch {
            guard revision == loadRevision else { return }
            e("AgendaViewModel -> load", error: error)
            loadFailed = true
        }
    }

    private func fetchHouse(userId: String) async throws -> House {
        var propertyId = try await repository.getUserOccupancy(userId: userId)?.propertyId
        if propertyId == nil {
            propertyId = try await repository.getLeaseHolderCurrentListing(userId: userId)?.propertyId
        }
        guard let id = propertyId else { return House() }
        async let events = repository.getUpcomingEvents(propertyId: id)
        async let completedEvents = repository.getCompletedEvents(propertyId: id)
        async let tasks = repository.getUncompletedTasks(propertyId: id)
        async let completedTasks = repository.getCompletedTasks(propertyId: id)
        async let occupants = repository.getCurrentOccupants(propertyId: id)
        return try await House(
            propertyId: id,
            events: events,
            completedEvents: completedEvents,
            tasks: tasks,
            completedTasks: completedTasks,
            occupants: occupants
        )
    }
}

extension AgendaViewModel {
    /// Primero las propias.
    var pendingTasks: [HouseTask] { house.tasks.filter(isOwn) + house.tasks.filter { !isOwn($0) } }

    func isOwn(_ task: HouseTask) -> Bool { task.assignedToUserId.lowercased() == userId }

    /// Título sin espacios sobrantes, o nil si está vacío o pasa de los 150 caracteres que admite la base.
    nonisolated static func validTitle(_ title: String) -> String? {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return (1...150).contains(title.unicodeScalars.count) ? title : nil
    }

    /// Devuelve si se guardó, para que el formulario solo se limpie entonces.
    /// De `date` solo cuenta el día y de `time`, la hora.
    func addEvent(title: String, date: Date, time: Date) async -> Bool {
        guard date.isTodayOrLater, let userId, let propertyId = house.propertyId, let title = Self.validTitle(title) else { return false }
        return await save {
            try await repository.createEvent(
                propertyId: propertyId, userId: userId, title: title, date: date.sqlDay, time: time.sqlTime
            )
        }
    }

    func addTask(title: String, assigneeId: String) async -> Bool {
        guard let propertyId = house.propertyId, let title = Self.validTitle(title) else { return false }
        return await save {
            try await repository.createTask(propertyId: propertyId, title: title, assignedToUserId: assigneeId)
        }
    }

    /// Marca la tarea al momento y la regresa si no se pudo guardar.
    func setDone(_ task: HouseTask, _ done: Bool) async {
        guard savingTaskIds.insert(task.id).inserted else { return }
        // Una carga en curso traería la tarea como estaba.
        loadRevision += 1
        showDone(task.id, done)
        do {
            try await repository.setTaskDone(id: task.id, done: done)
        } catch {
            e("AgendaViewModel -> setDone", error: error)
            showDone(task.id, !done)
            errorMessage = L10n.string("payments.error.generic")
        }
        savingTaskIds.remove(task.id)
        // Con otra tarea guardándose, recargar la mostraría como estaba.
        if savingTaskIds.isEmpty { await load(userId: userId) }
    }

    private func showDone(_ id: String, _ done: Bool) {
        if let index = house.tasks.firstIndex(where: { $0.id == id }) { house.tasks[index].done = done }
        if let index = house.completedTasks.firstIndex(where: { $0.id == id }) { house.completedTasks[index].done = done }
    }

    func delete(_ event: Event) async {
        _ = await save { try await repository.deleteEvent(id: event.id) }
    }

    func delete(_ task: HouseTask) async {
        _ = await save { try await repository.deleteTask(id: task.id) }
    }

    /// Un cambio a la vez; al terminar se vuelve a leer la casa.
    private func save(_ write: () async throws -> Void) async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            try await write()
        } catch {
            e("AgendaViewModel -> save", error: error)
            errorMessage = L10n.string("payments.error.generic")
            return false
        }
        await load(userId: userId)
        return true
    }
}
