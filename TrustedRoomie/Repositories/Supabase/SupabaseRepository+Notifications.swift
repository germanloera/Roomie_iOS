//
//  SupabaseRepository+Notifications.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/8/26.
//

import Supabase

public extension SupabaseRepository {
    
    func getNotifications(userId: String) async throws -> [Notification]{
        let client = await provider.awaitClient()
        let result : [Notification] =
        try await client
            .from("notifications")
            .select()
            .eq("user_id", value: userId)
            .eq("is_read", value: false)
            .execute()
            .value
        

        return result
    }
    
    
     func markAllAsRead(userId: String) async throws {
        let client = await provider.awaitClient()
        try await client.from("notifications")
             .update(["is_read": true])
             .eq("user_id", value: userId)
             .execute()
    }
    
    func markAsRead(notificationId: String) async throws {
       let client = await provider.awaitClient()
       try await client.from("notifications")
            .update(["is_read": true])
            .eq("id", value: notificationId)
            .execute()
   }
    
}

