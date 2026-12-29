//
//  PushMessageTests.swift
//  TrustedRoomieTests
//

import Foundation
import Testing
import UIKit
@testable import TrustedRoomie

@MainActor
struct PushMessageTests {

    @Test("Lee todos los campos y pasa los ids a minúsculas")
    func readsEveryField() {
        let message = PushMessage(userInfo: [
            "id": "ABC", "user_id": "USER-1", "kind": "chat", "title": "Ana", "subtitle": "Hola",
            "target_screen": "chat", "target_params": #"{"chat_id":"CHAT-9"}"#,
            "created_at": "2026-12-22T10:00:00+00:00"
        ])
        #expect(message.notificationId == "abc")
        #expect(message.userId == "user-1")
        #expect(message.kind == .chat)
        #expect(message.chatId == "chat-9")
        #expect(message.notification?.title == "Ana")
        #expect(message.isFor(userId: "User-1"))
        #expect(!message.isFor(userId: "user-2"))
    }

    @Test("Un aviso vacío no falla")
    func readsEmpty() {
        let message = PushMessage(userInfo: [:])
        #expect(message.kind == .general)
        #expect(message.title.isEmpty && message.subtitle.isEmpty)
        #expect(message.target == .inbox)
        #expect(message.notification == nil)
    }

    @Test("Tipos y parámetros inesperados usan los valores por defecto")
    func readsUnexpected() {
        let message = PushMessage(userInfo: ["id": 7, "kind": "nuevo", "target_params": "no es json"])
        #expect(message.notificationId == nil)
        #expect(message.kind == .general)
        #expect(message.targetParams.isEmpty)
    }

    @Test("Sin título ni subtítulo usa los de aps.alert")
    func fallsBackToAlert() {
        let dictionary = PushMessage(userInfo: ["aps": ["alert": ["title": "T", "body": "B"]]])
        #expect(dictionary.title == "T")
        #expect(dictionary.subtitle == "B")
        #expect(PushMessage(userInfo: ["aps": ["alert": "Texto"]]).subtitle == "Texto")
    }

    @Test("La bandeja admite un tipo que esta versión no conoce")
    func decodesUnknownKind() throws {
        let json = #"""
        {"id":"a","user_id":"u","kind":"nuevo","title":"T","subtitle":"S","is_read":false,
         "target_screen":null,"target_params":null,"created_at":"2026-12-22T10:00:00+00:00"}
        """#
        let row = try JSONDecoder().decode(TrustedRoomie.Notification.self, from: Data(json.utf8))
        #expect(row.kind == .general)
    }

    @Test("El icono de cada tipo existe", arguments: NotificationKindEnum.allCases)
    func iconExists(kind: NotificationKindEnum) {
        #expect(UIImage(named: kind.spec.icon) != nil)
    }
}

@MainActor
struct NotificationTargetTests {

    @Test("Reconoce cada pantalla", arguments: [
        ("payments", NotificationTarget.payments), ("incidents", .incidents), ("planner", .planner),
        ("roomies", .roomies), ("profile", .profile), ("inbox", .inbox), ("otra", .inbox)
    ])
    func parses(screen: String, expected: NotificationTarget) {
        #expect(NotificationTarget(screen: screen, params: [:]) == expected)
    }

    @Test("Chat y anuncio usan su id")
    func parsesParams() {
        #expect(NotificationTarget(screen: "chat", params: ["chat_id": "A"]) == .chat(chatId: "a"))
        #expect(NotificationTarget(screen: "chat", params: [:]) == .chat(chatId: nil))
        #expect(NotificationTarget(screen: "listing", params: ["listing_id": "L"]) == .listing(listingId: "l"))
        #expect(NotificationTarget(screen: "listing", params: [:]) == .inbox)
        #expect(NotificationTarget(screen: "inbox", params: ["invitation_id": "I"]) == .invitation(id: "i"))
        #expect(NotificationTarget(screen: "chat", params: ["invitation_id": "I", "chat_id": "C"]) == .invitation(id: "i"))
        #expect(NotificationTarget(screen: "roomies", params: ["invitation_id": "I"]) == .roomies)
        #expect(NotificationTarget(screen: nil, params: [:]) == nil)
    }

    @Test("Sin pantalla usa el destino del tipo")
    func usesKindDefault() {
        #expect(PushMessage(kind: .cost).target == .payments)
        #expect(PushMessage(kind: .event, targetScreen: "").target == .planner)
    }

    @Test("Pestañas de inquilino y titular", arguments: [UserRole.tenant, .leaseholder])
    func residentTabs(role: UserRole) {
        #expect(NotificationTarget.payments.destination(for: role) == .tab(HomeTabsTenantLeaseholder.payments.id))
        #expect(NotificationTarget.incidents.destination(for: role) == .tab(HomeTabsTenantLeaseholder.payments.id, section: .incidents))
        #expect(NotificationTarget.planner.destination(for: role) == .tab(HomeTabsTenantLeaseholder.planner.id))
        #expect(NotificationTarget.roomies.destination(for: role) == .tab(HomeTabsTenantLeaseholder.roomies.id))
        #expect(NotificationTarget.profile.destination(for: role) == .tab(HomeTabsTenantLeaseholder.profile.id))
        #expect(NotificationTarget.inbox.destination(for: role) == .screen(.NotificationRoute))
    }

    @Test("Sin la pestaña del destino se abre la bandeja")
    func fallsBackToInbox() {
        #expect(NotificationTarget.payments.destination(for: .registered) == .tab(HomeTabsRegistered.notifications.id))
        #expect(NotificationTarget.profile.destination(for: .registered) == .tab(HomeTabsRegistered.profile.id))
        #expect(NotificationTarget.payments.destination(for: .new) == .screen(.NotificationRoute))
    }

    @Test("Chat y anuncio son pantallas en cualquier rol", arguments: [UserRole.new, .registered, .tenant, .leaseholder])
    func screens(role: UserRole) {
        #expect(NotificationTarget.chat(chatId: "a").destination(for: role) == .screen(.Messages(chatId: "a")))
        #expect(NotificationTarget.chat(chatId: nil).destination(for: role) == .screen(.Chats))
        #expect(NotificationTarget.listing(listingId: "l").destination(for: role) == .screen(.ListingById(id: "l")))
        #expect(NotificationTarget.invitation(id: "i").destination(for: role) == .screen(.InvitationDetail(id: "i")))
    }
}
