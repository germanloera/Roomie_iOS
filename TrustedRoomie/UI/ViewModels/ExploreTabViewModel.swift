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
    private let auth: any AuthRepository
    
    
    public var isLoading: Bool = false
    public var errorMessage: String?
    public var properties : [ListingWithProperty] = []
    public var showListingCard = false
    public var selectedListing : ListingWithProperty = ListingWithProperty()
    
    
    var activeView: ExplorerView = .map
    
    public init(  locationrepository : LocationRepository? = nil,
                  supabaseRepository: any SupabaseRepositoryProtocol = SupabaseRepository.shared,
                  authRepository: any AuthRepository = AuthRepositoryImpl.shared,){
        self.auth = authRepository
        self.location = locationrepository ?? .shared
        self.repository = supabaseRepository
        
        getNearbyProperties()
    }
    
   
    public func setTab(_ view: ExplorerView) {
        activeView = view
    }
    
    
    /// Deja seleccionado el anuncio con ese id y lo devuelve, para abrir su detalle desde el mapa o la lista.
    public func select(id: String) -> ListingWithProperty {
        selectedListing = properties.first { $0.id == id } ?? ListingWithProperty(id: id)
        return selectedListing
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


