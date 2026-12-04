//
//  ExploreTabViewModel.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import Foundation
import SwiftUI
import Combine
import MapKit


@Observable
@MainActor
public final class ExploreTabViewModel : ObservableObject{
    
   
     let location: LocationRepository
    private let repository: any SupabaseRepositoryProtocol
    
    
    public var isLoading: Bool = false
    public var errorMessage: String?
    public var properties : [Property] = []
    
    var activeView: ExplorerView = .map
    
    public init(  locationrepository : LocationRepository? = nil,
                  supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,){
        self.location = locationrepository ?? .shared
        self.repository = supabaseRepository
        
        getNearbyProperties()
    }
    
   
    public func setTab(_ view: ExplorerView) {
        activeView = view
    }
    
    
    public func getNearbyProperties(){
        Task{
            do{
                self.properties = try await repository.getNearbyProperties()
                
            }catch{
                e("getNearbyProperties")
                e(error)
            }
        }
        
        
    }
    
    
    
    
    
}


