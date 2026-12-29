//
//  ReviewTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct ReviewTests {
    private let server = FakeSupabaseRepository()

    /// Respuesta de `getResidences`: "t" vivió en "p", de "l", y ya se mudó.
    private func movedOutTenant() async throws -> RoomiesViewModel {
        let json = """
        [{"property_id": "p", "joined_at": "2025-03-01", "exit_date": "2026-07-01",
          "name": "Casa Roma", "titular_user_id": "l", "titular_name": "Luis"}]
        """
        server.residences = try JSONDecoder().decode([Residence].self, from: Data(json.utf8))
        let auth = FakeAuthRepository()
        auth.current = .authenticated(userId: "T", email: nil, userData: User(id: "t"))
        let session = UserSessionManager(authRepository: FakeAuthRepository(), supabaseRepository: server)
        let vm = RoomiesViewModel(supabaseRepository: server, authRepository: auth, sessionManager: session)
        #expect(await eventually { vm.hasLoadedOccupancy && !vm.isLoading })
        return vm
    }

    @Test("Quien ya se mudó reseña al titular y al lugar por separado")
    func reviewsAfterMovingOut() async throws {
        let vm = try await movedOutTenant()
        let residence = try #require(vm.residences.first)
        #expect(vm.occupancy == nil && residence.titularTarget.name == "Luis")

        for target in [residence.titularTarget, residence.placeTarget] {
            vm.selectReview(target)
            vm.reviewStars = 4
            #expect(!vm.canSubmitReview)
            vm.reviewComment = " Bien "
            #expect(await vm.submitReview())
        }
        #expect(server.createdReviews == [
            NewReview(target: residence.titularTarget, authorUserId: "t", stars: 4, comment: "Bien"),
            NewReview(target: residence.placeTarget, authorUserId: "t", stars: 4, comment: "Bien")
        ])
        #expect(server.createdReviews.map(\.targetUserId) == ["l", nil])
    }

    @Test("Una reseña no cuenta para otra casa, otro tipo ni otra persona")
    func reviewed() async throws {
        let vm = try await movedOutTenant()
        let residence = try #require(vm.residences.first)
        server.writtenReviews = [
            Review(id: "1", propertyId: "otra", targetType: .lugar),
            Review(id: "2", propertyId: "p", targetType: .titular, targetUserId: "anterior")
        ]
        await vm.refreshResidences()
        #expect(!vm.hasReviewed(residence.placeTarget) && !vm.hasReviewed(residence.titularTarget))

        // Reseñado desde otro dispositivo: no se envía de nuevo
        server.writtenReviews.append(Review(id: "3", propertyId: "p", targetType: .lugar))
        vm.selectReview(residence.placeTarget)
        vm.reviewStars = 5
        vm.reviewComment = "Bien"
        #expect(await !vm.submitReview())
        #expect(server.createdReviews.isEmpty && vm.formErrorMessage == RoomiesError.alreadyReviewed.errorDescription)
        #expect(vm.hasReviewed(residence.placeTarget) && !vm.hasReviewed(residence.titularTarget))
    }
}
