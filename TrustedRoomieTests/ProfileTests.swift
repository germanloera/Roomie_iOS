//
//  ProfileTests.swift
//  TrustedRoomieTests
//

import Testing
@testable import TrustedRoomie

@MainActor
struct ProfileTests {
    private let server = FakeSupabaseRepository()

    private func makeModel() -> ProfileViewModel {
        ProfileViewModel(supabaseRepository: server, authRepository: FakeAuthRepository())
    }

    @Test("Sin datos cargados no se guarda nada: borraría el nombre y el correo")
    func doesNotSaveBeforeLoading() async {
        let vm = makeModel()
        vm.contact1.name = "Luis"
        #expect(!vm.canEdit)
        #expect(await !vm.saveChanges())
        #expect(server.writes.isEmpty)
    }

    @Test func savesTheUserAndBothContacts() async {
        let vm = makeModel()
        vm.user = User(id: "ana", email: "ana@example.com", name: "Ana")
        vm.contact1 = EmergencyContact(id: "1", name: "Luis")
        vm.contact2 = EmergencyContact(id: "2", name: "Eva")
        #expect(await vm.saveChanges())
        #expect(server.writes == ["update user Ana", "contacts"])
        #expect(server.savedContacts.map(\.name) == ["Luis", "Eva"])
    }

    @Test(arguments: ["update user", "contacts"])
    func aFailureIsShown(write: String) async {
        let vm = makeModel()
        vm.user = User(id: "ana", name: "Ana")
        server.failingWrite = write
        #expect(await !vm.saveChanges())
        #expect(!vm.isSaving)
        #expect(vm.errorMessage == L10n.string("payments.error.generic"))
    }

    @Test("Tocar Guardar dos veces guarda una sola vez")
    func doesNotSaveTwiceAtOnce() async {
        serveProfile()
        let vm = makeModel()
        vm.user = User(id: "ana", name: "Ana")
        var second: Bool?
        server.whileLoadingHistory = {
            #expect(vm.isSaving)
            second = await vm.saveChanges()
        }
        #expect(await vm.saveChanges())
        #expect(second == false && !vm.isSaving)
        #expect(server.writes == ["update user Ana", "contacts"])
    }

    private func makeOwner() -> ProfileViewModel {
        let vm = makeModel()
        vm.user = User(id: "ana", name: "Ana")
        vm.home = Property(id: "casa", titularUserId: "ANA", name: "Roma", ownerLivesInProperty: true)
        return vm
    }

    @Test func savesWhetherTheOwnerLivesThere() async {
        let vm = makeOwner()
        await vm.setLivesInHome(false)
        #expect(server.writes == ["lives casa false"])
        #expect(vm.home?.ownerLivesInProperty == false)
        #expect(vm.home?.name == "Roma")
        #expect(vm.homeErrorMessage == nil && !vm.isSavingHome)
    }

    @Test func theSwitchReturnsWhenSavingFails() async {
        let vm = makeOwner()
        server.failingWrite = "lives"
        await vm.setLivesInHome(false)
        #expect(vm.home?.ownerLivesInProperty == true)
        #expect(vm.homeErrorMessage == L10n.string("payments.error.generic"))
        #expect(!vm.isSavingHome)
    }

    @Test("La casa de otro titular no se puede cambiar")
    func doesNotChangeSomeoneElsesHome() async {
        let vm = makeOwner()
        vm.home?.titularUserId = "luis"
        #expect(!vm.ownsHome)
        await vm.setLivesInHome(false)
        #expect(server.writes.isEmpty)
    }

    // MARK: - Carga

    private func serveProfile() {
        server.currentUser = User(id: "ana", name: "Ana")
        server.emergencyContacts = [EmergencyContact(id: "1", name: "Luis"), EmergencyContact(id: "2", name: "Eva")]
        server.userHistory = [TenantResidenceHistory(id: "1", propertyName: "Narvarte", period: "2024 – 2025")]
        server.userReviews = [Review(id: "1", stars: 5), Review(id: "2", stars: 4)]
    }

    @Test func loadsReviewsRatingAndHistory() async {
        serveProfile()
        let vm = makeModel()
        #expect(vm.averageRating == nil)
        await vm.refreshUser()
        #expect(vm.reviews.map(\.id) == ["1", "2"])
        #expect(vm.averageRating == 4.5)
        #expect(vm.history.map(\.propertyName) == ["Narvarte"])
        #expect(vm.contact2.name == "Eva")
        #expect(!vm.loadFailed && !vm.isLoading)
    }

    @Test("Si falla la recarga se avisa y se conserva lo cargado; al reintentar se quita el aviso")
    func aFailedReloadKeepsTheData() async {
        serveProfile()
        let vm = makeModel()
        await vm.refreshUser()

        server.userReviews = nil
        await vm.refreshUser()
        #expect(vm.loadFailed && !vm.isLoading)
        #expect(vm.user.name == "Ana")
        #expect(vm.reviews.count == 2 && vm.history.count == 1)

        serveProfile()
        await vm.reload()
        #expect(!vm.loadFailed)
    }

    @Test("Una carga que falla no cambia las alertas al guardar")
    func aFailedLoadDoesNotAffectTheSaveAlerts() async {
        let vm = makeOwner()
        await vm.refreshUser()
        #expect(vm.loadFailed)
        #expect(vm.homeErrorMessage == nil)

        server.failingWrite = "update user"
        #expect(await !vm.saveChanges())
        #expect(vm.errorMessage == L10n.string("payments.error.generic"))
    }

    @Test func doesNotLoadTwiceAtOnce() async {
        serveProfile()
        let vm = makeModel()
        server.whileLoadingHistory = { await vm.reload() }
        await vm.reload()
        #expect(server.calls.count { $0 == "user" } == 1)
        #expect(vm.reviews.count == 2)
    }

    @Test("Una recarga que empezó antes de guardar no regresa el interruptor")
    func aReloadDoesNotUndoTheSwitch() async {
        serveProfile()
        server.occupancy = HouseOccupant(id: "o", propertyId: "casa", userId: "ana", role: .leaseholder, joinedAt: "2026-01-01")
        server.propertyRow = Property(id: "casa", titularUserId: "ana", name: "Roma", ownerLivesInProperty: true)
        let vm = makeOwner()
        server.whileLoadingHistory = { await vm.setLivesInHome(false) }
        await vm.refreshUser()
        #expect(vm.home?.ownerLivesInProperty == false)

        server.whileLoadingHistory = nil
        await vm.refreshUser()
        #expect(vm.home?.ownerLivesInProperty == true)
    }
}
