//
//  ChatViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/9/26.
//

import Foundation
import Observation
import SwiftUI
import Combine

/// ViewModel para la gestión del perfil de usuario, información de contacto de emergencia
/// y persistencia con SupabaseRepository y AuthRepository.
/// Equivalente en SwiftUI a `ProfileViewModel` de Jetpack Compose (`ui.vm`).
@Observable
@MainActor
public final class ChatViewModel {
    
    private let supabaseRepository: any SupabaseRepositoryProtocol
    public var chatRooms : [Chat] = []
    private let sessionManager: UserSessionManager
    
    
    public init(
        supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
        authRepository: any AuthRepository = AuthRepositoryImpl.shared,
        sessionManager: UserSessionManager = .shared
    ) {
        self.sessionManager = sessionManager
        self.supabaseRepository = supabaseRepository
        self.loadAllConversations()
    }
    
    func loadAllConversations(){
        Task{
            do{
                if let userId = self.sessionManager.userId{
                    self.chatRooms = try await self.supabaseRepository
                        .loadUserConversations(userId: userId)
                }
            }catch{
                e(error)
            }
        }
        
        
    }
    
}
