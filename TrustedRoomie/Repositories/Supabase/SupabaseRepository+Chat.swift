//
//  SupabaseRepository+Chat.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/9/26.
//
import Supabase
import Foundation

public extension SupabaseRepository {
    
    func loadUserConversations(userId: String) async throws -> [Chat]{
        let client = await provider.awaitClient()
        let chat : [Chat] = try await client
            .from("chats").select().eq("userId", value: userId).execute().value
        
        return chat
    }
}
