//
//  ListingViewModelTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

private struct FakeFlags: FlagsmithService {
    struct Failure: Error {}
    enum Answer { case on, off, missing, failure, never }
    var answer: Answer = .missing

    func initialize() async {}
    func getString(_ key: String) async throws -> String? { nil }
    func isEnabled(_ key: String) async throws -> Bool? {
        guard key == "show_exact_address" else { return nil }
        switch answer {
        case .on: return true
        case .off: return false
        case .missing: return nil
        case .failure: throw Failure()
        case .never:
            try await Task.sleep(for: .seconds(60))
            return false
        }
    }
}

@MainActor
struct ListingViewModelTests {
    private let server = FakeSupabaseRepository()

    init() {
        server.services = [ListingSharedService(id: "s", listingId: "l", name: "Internet", amount: 450)]
        server.amenities = [ListingAmenity(id: "a", listingId: "l", name: "Lavadora")]
        server.places = [ListingNearbyPlace(id: "p", listingId: "l", placeDescription: "Metro")]
        server.rules = [ListingRule(id: "r", listingId: "l", ruleText: "No fumar", displayOrder: 1)]
        server.photos = [ListingPhoto(id: "f", listingId: "l", photoUrl: "https://example.com/1.jpg")]
        server.listingReviews = [
            ListingReview(id: "1", targetType: .titular, stars: 5),
            ListingReview(id: "2", targetType: .lugar, stars: 2)
        ]
        server.owner = ListingOwner(name: "Ana López", nickname: "Ana", verified: true)
    }

    private func load(signedIn: Bool, into vm: ListingViewModel) async {
        await vm.loadListingInfo(id: "l", propertyId: "prop", includeReviews: signedIn)
    }

    @Test("Un invitado recibe los datos reales y nunca pide titular ni reseñas")
    func guest() async {
        let vm = ListingViewModel(supabaseRepository: server, flags: FakeFlags())
        await load(signedIn: false, into: vm)

        #expect(vm.services == server.services)
        #expect(vm.amenities == server.amenities)
        #expect(vm.places == server.places)
        #expect(vm.rules == server.rules)
        #expect(vm.photos == server.photos)
        #expect(vm.reviews.isEmpty && vm.owner == nil && vm.averageStars == nil)
        #expect(!server.calls.contains { $0.hasPrefix("reviews") || $0.hasPrefix("owner") })
    }

    @Test("Con sesión carga titular, reseñas y promedio; al cerrarla se borran")
    func signedIn() async {
        let vm = ListingViewModel(supabaseRepository: server, flags: FakeFlags())
        await load(signedIn: true, into: vm)

        #expect(vm.owner?.displayName == "Ana")
        #expect(vm.reviews.count == 2)
        #expect(vm.averageStars == 3.5)
        #expect(server.calls.contains("reviews prop") && server.calls.contains("owner prop"))

        await load(signedIn: false, into: vm)
        #expect(vm.reviews.isEmpty && vm.owner == nil)
    }

    @Test("Si una consulta falla, las demás secciones se cargan")
    func partialFailure() async {
        server.photos = nil
        server.owner = nil
        let vm = ListingViewModel(supabaseRepository: server, flags: FakeFlags())
        await load(signedIn: true, into: vm)

        #expect(vm.photos.isEmpty && vm.owner == nil)
        #expect(vm.services.count == 1 && vm.rules.count == 1)
        #expect(vm.reviews.count == 2)
    }

    @Test("Sin reseñas no hay promedio")
    func noReviews() async {
        server.listingReviews = []
        let vm = ListingViewModel(supabaseRepository: server, flags: FakeFlags())
        await load(signedIn: true, into: vm)
        #expect(vm.averageStars == nil)
    }

    @Test("La reseña se lee con el autor embebido")
    func decodesReview() throws {
        let json = #"{"id":"1","target_type":"lugar","stars":4,"comment":"Bien","users":{"name":"Luis","nickname":null}}"#
        let review = try JSONDecoder().decode(ListingReview.self, from: Data(json.utf8))
        #expect(review.targetType == .lugar && review.author?.displayName == "Luis")
    }

    @Test("Solo se muestra la dirección si el servidor la envía", arguments: [nil, "", "Calle 5"])
    func exactAddress(address: String?) {
        let message = LocationInfoMessage(visibleZone: "Centro", exactAddress: address).fullMessage
        #expect(message.contains("Calle 5") == (address == "Calle 5"))
        #expect(message.contains(L10n.Listing.visibleZone("Centro")) == (address != "Calle 5"))
    }

    @Test("Un anuncio con la dirección oculta se lee sin error")
    func decodesHiddenAddress() throws {
        let json = #"{"id":"1","exact_address":null,"latitude":18.512,"longitude":-88.301,"userid":null}"#
        let listing = try JSONDecoder().decode(ListingWithProperty.self, from: Data(json.utf8))
        #expect(listing.exactAddress == nil && listing.latitude == 18.512)
    }

    @Test("La dirección solo se oculta si el flag llega apagado", arguments: [
        (FakeFlags.Answer.on, true), (.off, false), (.missing, true), (.failure, true), (.never, true)
    ])
    fileprivate func exactAddressFlag(answer: FakeFlags.Answer, shows: Bool) async {
        let vm = ListingViewModel(
            supabaseRepository: server,
            flags: FakeFlags(answer: answer),
            flagTimeout: .milliseconds(50)
        )
        #expect(vm.showsExactAddress == nil)
        await load(signedIn: false, into: vm)
        #expect(vm.showsExactAddress == shows)
    }
}
