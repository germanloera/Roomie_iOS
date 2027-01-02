//
//  ContactVisibilityTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
@testable import TrustedRoomie

@MainActor
struct ContactVisibilityTests {
    private let server = FakeSupabaseRepository()
    private let session = UserSessionManager(
        authRepository: FakeAuthRepository(),
        supabaseRepository: FakeSupabaseRepository()
    )

    private func makeModel() -> ContactVisibilityViewModel {
        ContactVisibilityViewModel(repository: server, sessionManager: session)
    }

    private func signIn(_ id: String = "ana") {
        session.updateLocalUser(User(id: id, createdAt: "2026-12-01T00:00:00+00:00"))
    }

    @Test("Empieza apagado; al guardar se actualiza la sesión")
    func saves() async {
        let vm = makeModel()
        #expect(!vm.canEdit)
        signIn()
        #expect(vm.canEdit && !vm.isVisible)
        vm.setVisible(true)
        #expect(vm.isVisible && !vm.canEdit)
        #expect(await eventually { vm.canEdit })
        #expect(server.writes == ["visible ana true"])
        #expect(session.currentUser?.contactVisible == true && vm.errorMessage == nil)
    }

    @Test("Si falla, vuelve a su valor y muestra el error")
    func fails() async {
        signIn()
        server.failingWrite = "visible"
        let vm = makeModel()
        vm.setVisible(true)
        #expect(await eventually { vm.canEdit })
        #expect(!vm.isVisible && session.currentUser?.contactVisible == false)
        #expect(vm.errorMessage == L10n.string("settings.notifications.error.save"))
    }

    @Test("Mientras guarda no admite otro cambio")
    func ignoresASecondChange() async {
        signIn()
        let vm = makeModel()
        server.whileSaving = { vm.setVisible(false) }
        vm.setVisible(true)
        #expect(await eventually { vm.canEdit })
        #expect(server.writes == ["visible ana true"] && vm.isVisible)
    }

    @Test("Una respuesta que llega tras cambiar de usuario no toca la sesión nueva")
    func ignoresTheAnswerForAnotherUser() async {
        signIn()
        let vm = makeModel()
        server.whileSaving = { signIn("luis") }
        vm.setVisible(true)
        #expect(await eventually { vm.canEdit })
        #expect(session.currentUser?.id == "luis" && !vm.isVisible)
    }

    @Test("Guardar los datos personales no envía el interruptor ni las preferencias de avisos")
    func personalDataLeavesTheSwitchAlone() throws {
        let user = User(id: "ana", email: "ana@example.com", name: "Ana", nickname: "A", phone: "1", contactVisible: true)
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(UserUpdatePayload(user)))
        #expect(json as? [String: String] == ["email": "ana@example.com", "name": "Ana", "nickname": "A", "phone": "1"])
    }
}
