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
public final class NotificationsViewModel : ObservableObject{
    private let supabaseRepository: any SupabaseRepositoryProtocol
    private let authRepository: any AuthRepository
    public var user: User = User()
    
    public var notifications : [Notification] = []
    
    
    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared
    ) {
        self.supabaseRepository = supabaseRepository
        self.authRepository = authRepository
        getCurrentUserData()
        
    }
    
    func getCurrentUserData(){
        Task{
            do{
                self.user = try await supabaseRepository.getCurrentUserData()
            }catch{
                e(error)
            }
            
        }
    }
    
    func updateNotifications(userId: String){
        Task{
            
            do{
                
                let notif = try await supabaseRepository.getNotifications(userId: userId)
                notifications.append(contentsOf: notif)
                
            }catch{
                e(error)
            }
        }
        
        
    }
    
    
    func markAllAsRead(){
        if let userId = self.user.id {
            if !userId.isEmpty{
                Task{
                    do{
                        try await supabaseRepository.markAllAsRead(userId: userId)
                    }catch{
                        e(error)
                    }
                }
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
