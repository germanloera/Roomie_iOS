//
//  FakeSupabaseRepository.swift
//  TrustedRoomieTests
//

import Foundation
@testable import TrustedRoomie

/// Doble del repositorio: guarda lo que se le pide y falla cuando se le indica.
@MainActor
final class FakeSupabaseRepository: SupabaseRepositoryProtocol {
    struct Failure: Error {}

    let provider = SupabaseProvider.shared
    let persistence: any PersistenceRepositoryProtocol = PersistenceRepository.shared

    var userId: String? = "user-1"
    var inbox: [TrustedRoomie.Notification] = []
    var fails = false
    private(set) var calls: [String] = []
    /// Se ejecuta durante la consulta de la bandeja, antes de responder.
    var whileLoadingInbox: (() async -> Void)?
    /// Se ejecuta durante cada escritura, antes de responder.
    var whileSaving: (() async -> Void)?

    private func record(_ call: String) async throws {
        calls.append(call)
        await whileSaving?()
        if fails { throw Failure() }
    }

    // MARK: - Avisos

    func currentUserId() async -> String? { userId }

    func getNotifications(userId: String) async throws -> [TrustedRoomie.Notification] {
        let response = inbox
        await whileLoadingInbox?()
        if fails { throw Failure() }
        return response
    }

    func markAsRead(notificationId: String) async throws { try await record("read \(notificationId)") }
    func markAllAsRead(userId: String) async throws { try await record("readAll \(userId)") }
    func markChatNotificationsAsRead(userId: String, chatId: String) async throws {
        try await record("readChat \(chatId)")
    }
    func deleteNotification(id: String) async throws { try await record("delete \(id)") }
    func registerDeviceToken(_ token: String) async throws { try await record("register \(token)") }
    func unregisterDeviceToken(_ token: String) async throws { try await record("unregister \(token)") }

    func updateNotificationPreferences(userId: String, push: Bool, email: Bool) async throws -> User {
        try await record("preferences \(push) \(email)")
        return User(
            id: userId,
            pushNotificationsEnabled: push,
            emailNotificationsEnabled: email,
            createdAt: "2026-12-01T00:00:00+00:00"
        )
    }

    func updateContactVisible(userId: String, visible: Bool) async throws -> User {
        await whileSaving?()
        try write("visible \(userId) \(visible)")
        return User(id: userId, contactVisible: visible, createdAt: "2026-12-01T00:00:00+00:00")
    }

    // MARK: - Chat

    var chats: [ChatSummary] = []
    func getMyChats() async throws -> [ChatSummary] { chats }
    func getMessages(chatId: String) async throws -> [ChatMessage] { [] }
    func markChatRead(chatId: String) async throws {}
    func chatEvents(chatId: String?) -> AsyncStream<ChatEvent> { AsyncStream { _ in } }

    // MARK: - Explorar

    private(set) var searches: [ListingSearch] = []
    /// Respuesta de la búsqueda; recibe el número de llamada, desde 0.
    var onSearch: ((Int, ListingSearch) async throws -> [ListingWithProperty])?

    private(set) var cityRequests = 0
    /// Con nil, la consulta falla.
    var cities: [CityPlaces]? = []

    func getAvailableCities() async throws -> [CityPlaces] {
        cityRequests += 1
        guard let cities else { throw Failure() }
        return cities
    }

    func getNearbyProperties(_ search: ListingSearch) async throws -> [ListingWithProperty] {
        searches.append(search)
        guard let onSearch else { throw Failure() }
        return try await onSearch(searches.count - 1, search)
    }

    // MARK: - Detalle de un anuncio

    /// Con nil, la consulta falla.
    var services: [ListingSharedService]?
    var amenities: [ListingAmenity]?
    var places: [ListingNearbyPlace]?
    var rules: [ListingRule]?
    var photos: [ListingPhoto]?
    var listingReviews: [ListingReview]?
    var owner: ListingOwner?

    private func answer<T>(_ call: String, _ value: T?) throws -> T {
        calls.append(call)
        guard let value else { throw Failure() }
        return value
    }

    func getSharedServices(id: String) async throws -> [ListingSharedService] { try answer("services \(id)", services) }
    func getAmenities(id: String) async throws -> [ListingAmenity] { try answer("amenities \(id)", amenities) }
    func getNearbyPlaces(id: String) async throws -> [ListingNearbyPlace] { try answer("places \(id)", places) }
    func getRules(id: String) async throws -> [ListingRule] { try answer("rules \(id)", rules) }
    func getListingPhotos(id: String) async throws -> [ListingPhoto] { try answer("photos \(id)", photos) }
    func getListingReviews(propertyId: String) async throws -> [ListingReview] {
        try answer("reviews \(propertyId)", listingReviews)
    }
    func getListingOwner(propertyId: String) async throws -> ListingOwner? { try answer("owner \(propertyId)", owner) }

    // MARK: - Publicar, modificar y eliminar un anuncio

    /// Con nil, la consulta falla.
    var currentUser: User?
    var listingRow: Listing?
    var propertyRow: Property?
    var listing: ListingWithProperty?
    var ownListings: [ListingWithProperty]?
    /// La escritura que empieza con este texto falla.
    var failingWrite: String?
    private(set) var writes: [String] = []
    private(set) var savedPhotos: [ListingPhoto] = []
    private(set) var savedListing: Listing?

    private func write(_ call: String) throws {
        writes.append(call)
        if let failingWrite, call.hasPrefix(failingWrite) { throw Failure() }
    }

    func getCurrentUserData(policy: PersistencePolicy) async throws -> User { try answer("user", currentUser) }
    func getListing(id: String) async throws -> ListingWithProperty? { try answer("listing \(id)", listing) }
    func getListingRow(id: String) async throws -> Listing { try answer("listingRow \(id)", listingRow) }
    func getPropertyListingId(propertyId: String) async throws -> String? {
        listingRow?.propertyId == propertyId ? listingRow?.id : nil
    }
    func getPropertyRow(id: String) async throws -> Property { try answer("propertyRow \(id)", propertyRow) }
    func getOwnListings(userId: String) async throws -> [ListingWithProperty] { try answer("own \(userId)", ownListings) }

    func saveProperty(property: Property, saveLocally: Bool) async throws -> Property {
        try write("insert property")
        return property
    }
    func setOwnerLivesInProperty(_ lives: Bool, propertyId: String) async throws -> Property {
        try write("lives \(propertyId) \(lives)")
        return Property(id: propertyId, ownerLivesInProperty: lives)
    }
    func updateProperty(_ property: Property) async throws -> Property {
        try write("update property")
        return property
    }
    func saveListing(listing: Listing, saveLocally: Bool) async throws -> Listing {
        try write("insert listing")
        savedListing = listing
        return listing
    }
    func updateListing(_ listing: Listing) async throws -> Listing {
        try write("update listing")
        savedListing = listing
        return listing
    }
    func deleteListing(id: String) async throws { try write("delete listing") }
    func saveListingPhotos(photos: [ListingPhoto]) async throws {
        try write("insert listing_photos")
        savedPhotos = photos
    }
    func saveSharedServices(services: [ListingSharedService]) async throws { try write("insert listing_shared_services") }
    func saveListingRules(rules: [ListingRule]) async throws { try write("insert listing_rules") }
    func saveNearbyPlaces(places: [ListingNearbyPlace]) async throws { try write("insert listing_nearby_places") }
    func saveAmenities(amenities: [ListingAmenity]) async throws { try write("insert listing_amenities") }
    func deleteOtherListingRows(table: String, listingId: String, keepIds: [String]) async throws {
        try write("clean \(table) \(keepIds.count)")
    }
    /// Como el repositorio real, no hace nada si el usuario ya vive en una casa.
    func addTitularOccupant(propertyId: String, userId: String) async throws {
        guard occupancy == nil else { return }
        try write("occupant")
        occupancy = HouseOccupant(id: "o", propertyId: propertyId, userId: userId, role: .leaseholder)
    }
    func markUserAsLeaseholder(userId: String) async throws { try write("role") }

    // MARK: - Eliminar la cuenta

    var deleteAccountError: (any Error)?
    var onDeleteAccount: (() -> Void)?
    func deleteAccount() async throws {
        calls.append("deleteAccount")
        onDeleteAccount?()
        if let deleteAccountError { throw deleteAccountError }
    }

    // MARK: - Perfil

    private(set) var savedContacts: [EmergencyContact] = []
    /// Con nil, la consulta falla.
    var emergencyContacts: [EmergencyContact]?
    var userHistory: [TenantResidenceHistory]?
    var userReviews: [Review]?
    /// Se ejecuta durante la consulta del historial, antes de responder.
    var whileLoadingHistory: (() async -> Void)?

    func getEmergencyContacts(userId: String, policy: PersistencePolicy) async throws -> [EmergencyContact] {
        try answer("contacts \(userId)", emergencyContacts)
    }
    func getUserHistory(userId: String, policy: PersistencePolicy) async throws -> [TenantResidenceHistory] {
        await whileLoadingHistory?()
        return try answer("history \(userId)", userHistory)
    }
    func getUserReviews(userId: String, policy: PersistencePolicy) async throws -> [Review] {
        try answer("received \(userId)", userReviews)
    }

    func updateUserData(_ newData: User, saveLocally: Bool) async throws -> User {
        try write("update user \(newData.name)")
        return newData
    }
    func updateEmergencyContact(_ contacts: [EmergencyContact], saveLocally: Bool) async throws {
        try write("contacts")
        savedContacts = contacts
    }

    // MARK: - Inicio

    var currentListing: Listing?
    var occupancy: HouseOccupant?
    var payments: [SharedPayment] = []
    /// Error de cada lectura: "occupancy" o "incidents".
    var homeErrors: [String: any Error] = [:]

    func getLeaseHolderCurrentListing(userId: String) async throws -> Listing? { currentListing }
    func getUserOccupancy(userId: String) async throws -> HouseOccupant? {
        if let error = homeErrors["occupancy"] { throw error }
        return occupancy
    }
    var events: [Event] = []
    var tasks: [HouseTask] = []
    var incidents: [Incident] = []

    func getUpcomingEvents(propertyId: String) async throws -> [Event] { events.filter { !$0.isCompleted } }
    func getCompletedEvents(propertyId: String) async throws -> [Event] { events.filter(\.isCompleted) }
    /// Se ejecuta durante la lectura de las tareas pendientes, antes de responder.
    var whileLoadingTasks: (() async -> Void)?
    func getUncompletedTasks(propertyId: String) async throws -> [HouseTask] {
        let response = tasks.filter { !$0.done }
        await whileLoadingTasks?()
        return response
    }
    func getCompletedTasks(propertyId: String) async throws -> [HouseTask] { tasks.filter(\.done) }
    func createEvent(propertyId: String, userId: String, title: String, date: String, time: String) async throws {
        try write("event \(propertyId) \(userId) \(title) \(date) \(time)")
    }
    func createTask(propertyId: String, title: String, assignedToUserId: String) async throws {
        try write("task \(propertyId) \(title) \(assignedToUserId)")
        tasks.append(HouseTask(id: "nueva", propertyId: propertyId, title: title, assignedToUserId: assignedToUserId))
    }
    func setTaskDone(id: String, done: Bool) async throws {
        await whileSaving?()
        try write("done \(id) \(done)")
        for index in tasks.indices where tasks[index].id == id { tasks[index].done = done }
    }
    func deleteEvent(id: String) async throws { try write("deleteEvent \(id)") }
    func deleteTask(id: String) async throws {
        try write("deleteTask \(id)")
        tasks.removeAll { $0.id == id }
    }
    func getUpcomingPayments(propertyId: String) async throws -> [SharedPayment] {
        calls.append("payments \(propertyId)")
        return payments
    }
    func getIncidents(propertyId: String) async throws -> [Incident] {
        if let error = homeErrors["incidents"] { throw error }
        return incidents
    }
    var invitations: [Invitation] = []
    func getInvitations(listingId: String) async throws -> [Invitation] {
        calls.append("invitations \(listingId)")
        return invitations
    }

    // MARK: - Invitaciones

    var propertyInvitations: [Invitation] = []
    var propertyInvitationsError: (any Error)?
    func getPropertyInvitations(propertyId: String) async throws -> [Invitation] {
        calls.append("propertyInvitations \(propertyId)")
        if let propertyInvitationsError { throw propertyInvitationsError }
        return propertyInvitations
    }

    var invitation: Invitation?
    var invitationError: InvitationError?
    private(set) var sentInvitation: NewInvitation?

    func getInvitation(id: String) async throws -> Invitation? { invitation }
    func getPendingInvitation(listingId: String, recipientIds: [String]) async throws -> Invitation? { invitation }
    func sendInvitation(_ invitation: NewInvitation) async throws {
        if let invitationError { throw invitationError }
        sentInvitation = invitation
    }
    func respondInvitation(id: String, accept: Bool) async throws {
        try write("respond \(id) \(accept)")
        if let invitationError { throw invitationError }
    }
    func cancelInvitation(id: String) async throws {
        try write("cancel \(id)")
        if let invitationError { throw invitationError }
    }

    // MARK: - Salidas

    var exitRequests: [ExitRequest] = []
    var exitError: (any Error)?
    /// Cambia los datos cuando el servidor guarda, aunque después se pierda la respuesta.
    var onExitSaved: (() -> Void)?

    private func exit(_ call: String) throws {
        try write(call)
        onExitSaved?()
        if let exitError { throw exitError }
    }

    func getOpenExitRequests(propertyId: String) async throws -> [ExitRequest] { exitRequests }
    func requestExit(occupantId: String, reason: String, exitDate: String?) async throws {
        try exit("request \(occupantId) \(reason) \(exitDate ?? "null")")
    }
    func respondExit(id: String, accept: Bool, exitDate: String?) async throws {
        try exit("respond \(id) \(accept) \(exitDate ?? "null")")
    }
    func completeExit(id: String) async throws { try exit("complete \(id)") }

    /// Con nil, la consulta falla.
    var propertySummary: PropertySummary?
    func getPropertySummary(id: String) async throws -> PropertySummary { try answer("property \(id)", propertySummary) }
    var members: [HouseOccupant] = []
    var pastMembers: [HouseOccupant] = []
    func getCurrentOccupants(propertyId: String) async throws -> [HouseOccupant] { members }
    func getPastOccupants(propertyId: String) async throws -> [HouseOccupant] { pastMembers }
    /// Con nil, la consulta falla.
    var houseContacts: [HouseContact]? = []
    func getHouseContacts(propertyId: String) async throws -> [HouseContact] {
        try answer("houseContacts \(propertyId)", houseContacts)
    }
    var residences: [Residence] = []
    var writtenReviews: [Review] = []
    private(set) var createdReviews: [NewReview] = []
    func getResidences() async throws -> [Residence] { residences }
    func getReviewsWritten(authorUserId: String) async throws -> [Review] { writtenReviews }
    func createReview(_ review: NewReview) async throws { createdReviews.append(review) }

    // MARK: - Pagos

    var shares: [SharedPaymentShare] = []
    /// Con false, falla la lectura de las partes.
    var canReadShares = true
    var paymentError: (any Error)?
    /// Cambia los datos cuando el servidor guarda, aunque después se pierda la respuesta.
    var onPaymentSaved: (() -> Void)?

    private func pay(_ call: String) async throws {
        try write(call)
        await whileSaving?()
        onPaymentSaved?()
        if let paymentError { throw paymentError }
    }

    func getPaymentShares(propertyId: String) async throws -> [SharedPaymentShare] {
        try answer("shares \(propertyId)", canReadShares ? shares : nil)
    }
    func createSharedPayment(id: String, propertyId: String, name: String, total: Decimal, dueDate: String) async throws {
        try await pay("create \(id) \(propertyId) \(name) \(total) \(dueDate)")
    }
    func reportPayment(shareId: String, evidencePath: String?) async throws {
        try await pay("report \(shareId) \(evidencePath ?? "null")")
    }
    func reviewPayment(shareId: String, accept: Bool) async throws { try await pay("review \(shareId) \(accept)") }

    var rent: HouseRent?
    var rentAmounts: [HouseRentAmount] = []
    var equalShare: Double?
    /// Con false, falla la lectura de la renta.
    var canReadRent = true

    func getHouseRent(propertyId: String) async throws -> HouseRent? {
        if !canReadRent { throw Failure() }
        return rent
    }
    func getRentAmounts(propertyId: String) async throws -> [HouseRentAmount] { rentAmounts }
    func getRentEqualShare(propertyId: String) async throws -> Double? { equalShare }
    func setHouseRent(propertyId: String, total: Decimal, dueDay: Int, amounts: [String: Decimal]) async throws {
        try await pay("rent \(propertyId) \(total) \(dueDay) \(amounts.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" })")
    }
    func advanceRent(propertyId: String, month: String) async throws { try await pay("advance \(propertyId) \(month)") }
    func exemptRent(propertyId: String, userId: String, month: String) async throws {
        try await pay("exempt \(propertyId) \(userId) \(month)")
    }
    func settleShare(id: String) async throws { try await pay("settle \(id)") }
    func deleteSharedPayment(id: String) async throws { try await pay("delete \(id)") }

    func createIncident(id: String, propertyId: String, title: String, category: IncidentCategoryEnum, description: String) async throws {
        try await pay("incident \(id) \(propertyId) \(title) \(category.rawValue) \(description)")
    }
    func resolveIncident(id: String) async throws { try await pay("resolve \(id)") }

    // MARK: - Sin uso en estas pruebas

    func hasActiveAuthenticatedSession() async -> Bool { false }
    func getAvailableListing(policy: PersistencePolicy) async throws -> [Listing] { throw Failure() }
    func startListingChat(listingId: String) async throws -> String { throw Failure() }
    func sendMessage(id: String, chatId: String, senderId: String, text: String) async throws -> ChatMessage { throw Failure() }
}
