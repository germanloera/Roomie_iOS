//
//  SupabaseRepository+Explore.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/4/26.
//
import Supabase
import Foundation

public extension SupabaseRepository {
    
    func getNearbyProperties() async throws -> [Property]{
      
            let client = await provider.awaitClient()

            let properties: [Property] =
            try await client
                .from("properties")
                .select()
               // .eq("user_id", value: userId)
                .execute()
                .value

            return properties
        
    }
    
    
}
