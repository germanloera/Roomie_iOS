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

    // MARK: - Chat

    func getMyChats() async throws -> [ChatSummary] { [] }
    func getMessages(chatId: String) async throws -> [ChatMessage] { [] }
    func markChatRead(chatId: String) async throws {}
    func chatEvents(chatId: String?) -> AsyncStream<ChatEvent> { AsyncStream { _ in } }

    // MARK: - Explorar

    private(set) var searches: [ListingSearch] = []
    /// Respuesta de la búsqueda; recibe el número de llamada, desde 0.
    var onSearch: ((Int, ListingSearch) async throws -> [ListingWithProperty])?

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

    // MARK: - Sin uso en estas pruebas

    func hasActiveAuthenticatedSession() async -> Bool { false }
    func getCurrentUserData(policy: PersistencePolicy) async throws -> User { throw Failure() }
    func getEmergencyContacts(userId: String, policy: PersistencePolicy) async throws -> [EmergencyContact] { throw Failure() }
    func updateUserData(_ newData: User, saveLocally: Bool) async throws -> User { throw Failure() }
    func markUserAsLeaseholder(userId: String) async throws { throw Failure() }
    func updateEmergencyContact(_ contacts: [EmergencyContact], saveLocally: Bool) async throws { throw Failure() }
    func getAvailableListing(policy: PersistencePolicy) async throws -> [Listing] { throw Failure() }
    func getUserHistory(userId: String, policy: PersistencePolicy) async throws -> [TenantResidenceHistory] { throw Failure() }
    func saveProperty(property: Property, saveLocally: Bool) async throws -> Property { throw Failure() }
    func saveListing(listing: Listing, saveLocally: Bool) async throws -> Listing { throw Failure() }
    func saveSharedServices(services: [ListingSharedService]) async throws { throw Failure() }
    func saveListingRules(rules: [ListingRule]) async throws { throw Failure() }
    func saveNearbyPlaces(places: [ListingNearbyPlace]) async throws { throw Failure() }
    func saveAmenities(amenities: [ListingAmenity]) async throws { throw Failure() }
    func getListing(id: String) async throws -> ListingWithProperty? { throw Failure() }
    func getUserReviews(userId: String, policy: PersistencePolicy) async throws -> [Review] { throw Failure() }
    func startListingChat(listingId: String) async throws -> String { throw Failure() }
    func sendMessage(id: String, chatId: String, senderId: String, text: String) async throws -> ChatMessage { throw Failure() }
    func getUpcomingEvents(propertyId: String) async throws -> [Event] { throw Failure() }
    func getUncompletedTasks(propertyId: String) async throws -> [HouseTask] { throw Failure() }
    func getUpcomingPayments(propertyId: String) async throws -> [SharedPayment] { throw Failure() }
    func getIncidents(propertyId: String) async throws -> [Incident] { throw Failure() }
    func getInvitations(listingId: String) async throws -> [Invitation] { throw Failure() }
    func getLeaseHolderCurrentListing(userId: String) async throws -> Listing? { throw Failure() }
    func getUserOccupancy(userId: String) async throws -> HouseOccupant? { throw Failure() }
    func addTitularOccupant(propertyId: String, userId: String) async throws { throw Failure() }
    func getPropertySummary(id: String) async throws -> PropertySummary { throw Failure() }
    func getCurrentOccupants(propertyId: String) async throws -> [HouseOccupant] { throw Failure() }
    func getPastOccupants(propertyId: String) async throws -> [HouseOccupant] { throw Failure() }
    func getPendingExitRequest(propertyId: String, tenantUserId: String) async throws -> ExitRequest? { throw Failure() }
    func createExitRequest(_ request: NewExitRequest) async throws { throw Failure() }
    func markOccupantExitProposed(occupantId: String) async throws { throw Failure() }
    func getReviewsWritten(propertyId: String, authorUserId: String) async throws -> [Review] { throw Failure() }
    func getAverageStars(userId: String) async throws -> Double? { throw Failure() }
    func createReview(_ review: NewReview) async throws { throw Failure() }
}
