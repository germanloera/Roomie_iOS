//
//  ChatViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/9/26.
//

import Foundation
import Observation

/// Lista de chats del usuario, actualizada en vivo mientras la pantalla está visible.
/// Equivalente en SwiftUI a `ChatViewModel` de Jetpack Compose (`ui.vm`).
@Observable
@MainActor
public final class ChatViewModel {

    public private(set) var chatRooms: [ChatSummary] = []
    public private(set) var hasLoaded = false
    public private(set) var loadFailed = false

    private let repository: any SupabaseRepositoryProtocol
    @ObservationIgnored private var userId: String?
    @ObservationIgnored private var isVisible = false
    @ObservationIgnored private let reloadTaskHolder = TaskHolder()
    /// Identifica la carga vigente; las respuestas de cargas anteriores se descartan.
    @ObservationIgnored private var loadRevision = 0

    public init(supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared) {
        self.repository = supabaseRepository
    }

    /// Carga la lista y la mantiene al día hasta que se cancele la tarea (la pantalla deja de verse).
    public func run(userId: String?) async {
        if userId != self.userId {
            self.userId = userId
            chatRooms = []
            hasLoaded = false
            loadFailed = false
            loadRevision += 1
        }
        guard userId != nil else { return }

        isVisible = true
        defer {
            isVisible = false
            reloadTaskHolder.cancel()
        }

        async let firstLoad: Void = load()
        for await _ in repository.chatEvents(chatId: nil) {
            scheduleReload()
        }
        _ = await firstLoad
    }

    /// La tarea de la pantalla sigue viva en segundo plano, así que al volver hay que recargar.
    public func reloadIfVisible() {
        guard isVisible else { return }
        scheduleReload()
    }

    /// Varios mensajes seguidos provocan una sola recarga.
    private func scheduleReload() {
        guard reloadTaskHolder.task == nil else { return }
        reloadTaskHolder.task = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            // Un evento que llegue durante la carga programa otra
            reloadTaskHolder.task = nil
            await load()
        }
    }

    public func load() async {
        loadRevision += 1
        let revision = loadRevision
        do {
            let chats = try await repository.getMyChats()
            guard revision == loadRevision else { return }
            // Un chat recién abierto y sin mensajes no aparece todavía en la lista
            chatRooms = chats.filter { $0.lastMessage != nil }
            hasLoaded = true
            loadFailed = false
        } catch {
            guard revision == loadRevision, !Task.isCancelled else { return }
            e("ChatViewModel -> load", error: error)
            loadFailed = true
        }
    }
}
