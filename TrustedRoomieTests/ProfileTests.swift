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
        #expect(vm.errorMessage == L10n.string("payments.error.generic"))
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
}
