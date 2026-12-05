//
//  SupabaseRepository+Explore.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/4/26.
//
import Supabase
import Foundation

public extension SupabaseRepository {
    
    func getNearbyProperties() async throws -> [ListingWithProperty]{
      
            let client = await provider.awaitClient()

            let properties: [ListingWithProperty] =
            try await client
                .from("listings_with_properties")
                .select()
               // .eq("user_id", value: userId)
                .execute()
                .value

            return properties
        
    }
    
    
}
