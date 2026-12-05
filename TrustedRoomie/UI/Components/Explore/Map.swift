//
//  Map.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import MapKit  // Descomentar al integrar MapKit nativo de Apple
import SwiftUI

/// Vista interactiva de mapa para exploración de habitaciones.
/// Equivalente en SwiftUI al composable `Map` de Jetpack Compose (`ui.components.explore`).
///
/// NOTA DE MIGRACIÓN (Regla 7):
/// La implementación con Apple Maps (MapKit) se encuentra traducida y comentada abajo
/// para ser activada en la siguiente fase de desarrollo de mapas iOS.
public struct MapView: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @EnvironmentObject public var vm : ExploreTabViewModel

    @State private var selectedPlaceID: String?
    @State private var showCard = false

    public var onListButtonTap: (() -> Void)?
    public var onCardTap: ((String) -> Void)?

    public init(
        onListTap: (() -> Void)? = nil,
        onCardTap: ((String) -> Void)? = nil
    ) {
        self.onListButtonTap = onListTap
        self.onCardTap = onCardTap
    }

    public var body: some View {
        ZStack {

            Group {
                let initialPosition = MapCameraPosition.region(
                    MKCoordinateRegion(
                        center: CLLocationCoordinate2D(latitude: vm.location.currentLocation?.latitude ?? 0.0, longitude: vm.location.currentLocation?.longitude ?? 0.0),
                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                    ))
                
                Map(initialPosition: initialPosition, selection: $selectedPlaceID) {
                    
                    ForEach(vm.properties, id: \.id){ item in
                        let place = item.getMapPlace()
                        Marker(place.title, coordinate: place.coordinate).tag(place.id)
                    }
                    
                    
                }
                .mapStyle(.standard(elevation: .flat))
                .mapControls {
                    MapCompass()
                    MapScaleView()
                }
                .ignoresSafeArea()
                .onChange(of: selectedPlaceID) { oldValue, newValue in
                    
                    if newValue != nil {
                        vm.selectedListing = vm.properties.first(where: {$0.id == newValue}) ?? ListingWithProperty()
                        withAnimation(.easeIn(duration: 0.35)) {
                            showCard = true
                        }
                    }
                    
                }
            }
            // =========================================================================
            // Capa de Controles y Tarjeta superpuesta (ConstraintLayout en Compose)
            
            VStack(spacing: 0) {

                // Chips de filtro y cambio a vista de lista
                HStack {
                    GlassChip(text: "3 Results")

                    Spacer()

                    Button {
                        if let onListButtonTap {
                            onListButtonTap()
                        }
                    } label: {
                        GlassChip(
                            text: "Lista",
                            iconName: "ic_list_lines"
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.top, 60)

                Spacer()

                if showCard {
                    let selected  = vm.selectedListing
                    MapListingCard(
                        item: ListingCardItem(
                            title: selected.name.orEmpty,
                            location: selected.zone.orEmpty,
                            price: "\(selected.price.orZero)",
                            roommateCount: "\(selected.roomsCount.orZero)",
                            description: selected.description.orEmpty,
                            photoName: selected.coverPhotoUrl.orDefaul("listing_placeholder_large")
                        )
                    ) {
                        if let onCardTap {
                            onCardTap(selected.id.orEmpty)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(1)

                }

            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

