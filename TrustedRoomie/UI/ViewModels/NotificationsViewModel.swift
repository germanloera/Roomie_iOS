//
//  NotificationsViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/8/26.
//

import Observation
import Combine

@Observable
@MainActor
public final class NotificationsViewModel: ObservableObject {
    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let sessionManager: UserSessionManager

    public var currentUser: User? {
        sessionManager.currentUser
    }

    public var notifications: [Notification] = []

    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        sessionManager: UserSessionManager = UserSessionManager.shared
    ) {
        self.supabaseRepository = supabaseRepository
        self.sessionManager = sessionManager
    }

    func loadNotifications() async {
        do {
            let user = try await sessionManager.getCurrentUser()
            guard let userId = user.id, !userId.isEmpty else { return }
            let notif = try await supabaseRepository.getNotifications(userId: userId)
            self.notifications = notif
        } catch {
            e(error)
        }
    }

    func updateNotifications(userId: String) {
        Task {
            do {
                let notif = try await supabaseRepository.getNotifications(userId: userId)
                notifications = notif
            } catch {
                e(error)
            }
        }
    }

    func markAllAsRead() {
        guard let userId = sessionManager.userId, !userId.isEmpty else { return }
        Task {
            do {
                try await supabaseRepository.markAllAsRead(userId: userId)
            } catch {
                e(error)
            }
        }
    }
    
    
    func markAsRead(id: String){
        Task{
            do{
                try await supabaseRepository.markAsRead(notificationId: id)
            }catch{
                e(error)
            }
        }
    }
    
}
