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

    /// Espacio sobre los controles del mapa; por defecto, el del buscador de `MapTop`.
    var mapTopPadding: CGFloat = 60

    public var body: some View {
        
        VStack(spacing: 0) {
     
                switch vm.activeView {
                case .map:
                    MapView(
                        topPadding: mapTopPadding,
                        onListTap: {
                            vm.setTab(.list)
                        },
                        onCardTap: { id in
                            router?.navigate(to: HomeRoute.ListingDetails(id: id, listing: vm.listing(id: id)))
                        
                        }
                        
                        
                    )
                case .list:
                    ExploreList(
                        onMapTap: {
                            vm.setTab(.map)
                        },
                        onCardTap: {id in
                            router?.navigate(to: HomeRoute.ListingDetails(id: id, listing: vm.listing(id: id)))
                        }
                    )
            
                    
                }
            
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environmentObject(vm)
        .task { vm.start() }
        .onReceive(NotificationCenter.default.publisher(for: .listingsChanged)) { _ in vm.refresh() }
        .onChange(of: vm.locationStatus) { vm.onLocationStatusChanged() }
       
    }
}

// Typealiases para compatibilidad nominal con el archivo Kotlin (`Explore.kt`).

