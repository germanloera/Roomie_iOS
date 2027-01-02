//
//  SupabaseRepository.swift
//  TrustedRoomie
//
//  Created by Senior iOS Architect on 11/26/26.
//

import Foundation

/// Protocolo base para el repositorio de datos de Supabase.
public protocol SupabaseRepositoryProtocol: Sendable {
    var provider: SupabaseProvider { get }
    var persistence: any PersistenceRepositoryProtocol { get }

    func getCurrentUserData(policy: PersistencePolicy) async throws -> User
    func hasActiveAuthenticatedSession() async -> Bool
    func getEmergencyContacts(userId: String, policy: PersistencePolicy) async throws -> [EmergencyContact]
    @discardableResult
    func updateUserData(_ newData: User, saveLocally: Bool) async throws -> User
    func markUserAsLeaseholder(userId: String) async throws
    func deleteAccount() async throws
    func updateEmergencyContact(_ contacts: [EmergencyContact], saveLocally: Bool) async throws
    func getAvailableListing(policy: PersistencePolicy) async throws -> [Listing]
    func getUserHistory(userId: String, policy: PersistencePolicy) async throws -> [TenantResidenceHistory]

    func saveProperty(property: Property, saveLocally: Bool) async throws -> Property
    func saveListing(listing: Listing, saveLocally: Bool) async throws -> Listing
    func saveSharedServices(services: [ListingSharedService]) async throws
    func saveListingRules(rules: [ListingRule]) async throws
    func saveNearbyPlaces(places: [ListingNearbyPlace]) async throws
    func saveAmenities(amenities: [ListingAmenity]) async throws
    func saveListingPhotos(photos: [ListingPhoto]) async throws
    func getListingRow(id: String) async throws -> Listing
    func getPropertyRow(id: String) async throws -> Property
    func getPropertyListingId(propertyId: String) async throws -> String?
    func getOwnListings(userId: String) async throws -> [ListingWithProperty]
    func updateProperty(_ property: Property) async throws -> Property
    func setOwnerLivesInProperty(_ lives: Bool, propertyId: String) async throws -> Property
    func updateListing(_ listing: Listing) async throws -> Listing
    func deleteListing(id: String) async throws
    func deleteOtherListingRows(table: String, listingId: String, keepIds: [String]) async throws

    func getAvailableCities() async throws -> [CityPlaces]
    func getNearbyProperties(_ search: ListingSearch) async throws -> [ListingWithProperty]
    func getListing(id: String) async throws -> ListingWithProperty?
    func getSharedServices(id: String) async throws -> [ListingSharedService]
    func getAmenities(id: String) async throws  -> [ListingAmenity]
    func getNearbyPlaces(id: String) async throws  -> [ListingNearbyPlace]
    func getRules(id: String) async throws  -> [ListingRule]
    func getListingPhotos(id: String) async throws -> [ListingPhoto]
    func getListingReviews(propertyId: String) async throws -> [ListingReview]
    func getListingOwner(propertyId: String) async throws -> ListingOwner?
    func getUserReviews(userId: String, policy: PersistencePolicy) async throws -> [Review]
    
    func getNotifications(userId: String) async throws -> [Notification]
    func markAllAsRead(userId: String) async throws
    func markAsRead(notificationId: String) async throws
    func markChatNotificationsAsRead(userId: String, chatId: String) async throws
    func deleteNotification(id: String) async throws
    func currentUserId() async -> String?
    func registerDeviceToken(_ token: String) async throws
    func unregisterDeviceToken(_ token: String) async throws
    func updateNotificationPreferences(userId: String, push: Bool, email: Bool) async throws -> User
    func updateContactVisible(userId: String, visible: Bool) async throws -> User
    
    func getMyChats() async throws -> [ChatSummary]
    func startListingChat(listingId: String) async throws -> String
    func markChatRead(chatId: String) async throws
    func getMessages(chatId: String) async throws -> [ChatMessage]
    func sendMessage(id: String, chatId: String, senderId: String, text: String) async throws -> ChatMessage
    func chatEvents(chatId: String?) -> AsyncStream<ChatEvent>

    func getUpcomingEvents(propertyId: String) async throws -> [Event]
    func getUncompletedTasks(propertyId: String) async throws -> [HouseTask]
    func getCompletedEvents(propertyId: String) async throws -> [Event]
    func getCompletedTasks(propertyId: String) async throws -> [HouseTask]
    func createEvent(propertyId: String, userId: String, title: String, date: String, time: String) async throws
    func createTask(propertyId: String, title: String, assignedToUserId: String) async throws
    func setTaskDone(id: String, done: Bool) async throws
    func deleteEvent(id: String) async throws
    func deleteTask(id: String) async throws
    func getUpcomingPayments(propertyId: String) async throws -> [SharedPayment]
    func getPaymentShares(propertyId: String) async throws -> [SharedPaymentShare]
    func createSharedPayment(id: String, propertyId: String, name: String, total: Decimal, dueDate: String) async throws
    func reportPayment(shareId: String, evidencePath: String?) async throws
    func reviewPayment(shareId: String, accept: Bool) async throws
    func getHouseRent(propertyId: String) async throws -> HouseRent?
    func getRentAmounts(propertyId: String) async throws -> [HouseRentAmount]
    func setHouseRent(propertyId: String, total: Decimal, dueDay: Int, amounts: [String: Decimal]) async throws
    func getRentEqualShare(propertyId: String) async throws -> Double?
    func advanceRent(propertyId: String, month: String) async throws
    func exemptRent(propertyId: String, userId: String, month: String) async throws
    func settleShare(id: String) async throws
    func deleteSharedPayment(id: String) async throws
    func getIncidents(propertyId: String) async throws -> [Incident]
    func createIncident(id: String, propertyId: String, title: String, category: IncidentCategoryEnum, description: String) async throws
    func resolveIncident(id: String) async throws
    func getInvitations(listingId: String) async throws -> [Invitation]
    func getPropertyInvitations(propertyId: String) async throws -> [Invitation]
    func getInvitation(id: String) async throws -> Invitation?
    func getPendingInvitation(listingId: String, recipientIds: [String]) async throws -> Invitation?
    func sendInvitation(_ invitation: NewInvitation) async throws
    func respondInvitation(id: String, accept: Bool) async throws
    func cancelInvitation(id: String) async throws
    func getLeaseHolderCurrentListing(userId: String) async throws -> Listing?

    func getUserOccupancy(userId: String) async throws -> HouseOccupant?
    func addTitularOccupant(propertyId: String, userId: String) async throws
    func getPropertySummary(id: String) async throws -> PropertySummary
    func getCurrentOccupants(propertyId: String) async throws -> [HouseOccupant]
    func getPastOccupants(propertyId: String) async throws -> [HouseOccupant]
    func getHouseContacts(propertyId: String) async throws -> [HouseContact]
    func getOpenExitRequests(propertyId: String) async throws -> [ExitRequest]
    func requestExit(occupantId: String, reason: String, exitDate: String?) async throws
    func respondExit(id: String, accept: Bool, exitDate: String?) async throws
    func completeExit(id: String) async throws
    func getResidences() async throws -> [Residence]
    func getReviewsWritten(authorUserId: String) async throws -> [Review]
    func createReview(_ review: NewReview) async throws
}

public extension SupabaseRepositoryProtocol {
    func getCurrentUserData() async throws -> User {
        try await getCurrentUserData(policy: .remoteOnly(saveLocally: true))
    }

    func getEmergencyContacts(userId: String) async throws -> [EmergencyContact] {
        try await getEmergencyContacts(userId: userId, policy: .remoteOnly(saveLocally: false))
    }

    @discardableResult
    func updateUserData(_ newData: User) async throws -> User {
        try await updateUserData(newData, saveLocally: false)
    }

    func updateEmergencyContact(_ contacts: [EmergencyContact]) async throws {
        try await updateEmergencyContact(contacts, saveLocally: false)
    }

    func getAvailableListing() async throws -> [Listing] {
        try await getAvailableListing(policy: .remoteOnly(saveLocally: false))
    }

    func getUserHistory(userId: String) async throws -> [TenantResidenceHistory] {
        try await getUserHistory(userId: userId, policy: .remoteOnly(saveLocally: false))
    }

    func saveProperty(property: Property) async throws -> Property {
        try await saveProperty(property: property, saveLocally: false)
    }

    func saveListing(listing: Listing) async throws -> Listing {
        try await saveListing(listing: listing, saveLocally: false)
    }
}

/// Repositorio central que mantiene una referencia a SupabaseProvider
/// y expone operaciones de consulta y mutación mediante Postgrest,
/// con soporte opcional de persistencia local mediante PersistenceRepository.
nonisolated public final class SupabaseRepository: SupabaseRepositoryProtocol, @unchecked Sendable {

    nonisolated public static let shared = SupabaseRepository()

    public let provider: SupabaseProvider
    public let persistence: any PersistenceRepositoryProtocol

    public nonisolated init(
        provider: SupabaseProvider = .shared,
        persistence: any PersistenceRepositoryProtocol = PersistenceRepository.shared
    ) {
        self.provider = provider
        self.persistence = persistence
    }
}
