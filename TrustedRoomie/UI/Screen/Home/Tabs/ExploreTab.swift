//
//  ExploreTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation



/// Pestaña principal de exploración que conmuta entre mapa y lista de roomies.
/// Equivalente en SwiftUI al composable `ExploreTab` de Jetpack Compose (`ui.screen.home.tabs`).



/// Contenido visual de la pestaña de exploración.
/// Equivalente en SwiftUI al composable `ExploreTabContent` de Jetpack Compose.
@MainActor
struct ExploreTab: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @StateObject private var vm = ExploreTabViewModel()
   

    public var body: some View {
        
        VStack(spacing: 0) {
     
                switch vm.activeView {
                case .map:
                    MapView(
                        onListTap: {
                            vm.setTab(.list)
                        },
                        onCardTap: { id in
                            router?.navigate(to: HomeRoute.ListingDetails(id: id, listing: vm.selectedListing))
                        
                        }
                        
                        
                    )
                case .list:
                    ExploreList(
                        onMapTap: {
                            vm.setTab(.map)
                        },
                        onCardTap: {id in
                            router?.navigate(to: HomeRoute.ListingDetails(id: id, listing: vm.selectedListing))
                        }
                    )
            
                    
                }
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environmentObject(vm)
       
    }
}

// Typealiases para compatibilidad nominal con el archivo Kotlin (`Explore.kt`).

