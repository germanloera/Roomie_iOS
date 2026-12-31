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
    @FocusState private var isTyping: Bool

    public var body: some View {
        
        VStack(spacing: 0) {
     
                switch vm.activeView {
                case .map:
                    MapView(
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
        // Tocar el mapa, una ciudad o un botón guarda el teclado, que taparía el resultado.
        .simultaneousGesture(TapGesture().onEnded { isTyping = false })
        .safeAreaInset(edge: .top) { searchField }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .environmentObject(vm)
        .errorAlert(Binding(get: { vm.placeError }, set: { vm.placeError = $0 }))
        .task { vm.start() }
        .onReceive(NotificationCenter.default.publisher(for: .listingsChanged)) { _ in vm.refresh() }
        .onChange(of: vm.locationStatus) { vm.onLocationStatusChanged() }
        .onChange(of: statusMessage) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
       
    }

    /// Lo que VoiceOver anuncia al cambiar.
    private var statusMessage: String? {
        if vm.showsError { return L10n.string("explore.search_failed") }
        if vm.showsNoMatches { return L10n.string("explore.no_matches") }
        let isEmpty = vm.activeView == .map ? vm.showsEmptyMap : vm.showsEmptyMessage
        return isEmpty ? L10n.string("explore.empty_area") : nil
    }

    private var searchField: some View {
        InputWithIcon(
            placeHolder: "explore.search_placeholder",
            text: Binding(get: { vm.searchText }, set: { vm.filter($0) }),
            showsClearButton: true
        )
        .focused($isTyping)
        .submitLabel(.search)
        .onSubmit { vm.submitSearch() }
        .padding(.horizontal, 15)
        .padding(.bottom, 10)
        // Opaco: con material, el texto del campo no llega a 4.5:1 sobre el mapa oscuro.
        .background(Color.roomie.paper)
    }
}

// Typealiases para compatibilidad nominal con el archivo Kotlin (`Explore.kt`).

