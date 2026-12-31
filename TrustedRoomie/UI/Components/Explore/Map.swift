//
//  Map.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import MapKit
import SwiftUI

/// Mapa de Explorar: anuncios de la zona buscada, posición del usuario y controles superpuestos.
/// Equivalente en SwiftUI al composable `Map` de Jetpack Compose (`ui.components.explore`).
public struct MapView: View {
    @EnvironmentObject public var vm: ExploreTabViewModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @Namespace private var mapScope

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
        @Bindable var vm = vm

        ZStack {
            Map(position: $vm.cameraPosition, selection: $vm.selectedPlaceID, scope: mapScope) {
                UserAnnotation()

                if vm.showsCities {
                    ForEach(vm.visibleCities, id: \.bounds) { city in
                        Annotation(city.city, coordinate: city.center) { cityButton(city) }
                    }
                    .annotationTitles(.hidden)
                } else {
                    ForEach(vm.pins) { pin in
                        Marker(pin.title, coordinate: pin.coordinate).tag(pin.id)
                    }
                }
            }
            .mapStyle(.standard(elevation: .flat))
            // El botón de ubicación va con los demás controles: aquí quedaría bajo la barra de estado.
            .mapControls {}
            // Arriba encuadra bajo el buscador. Abajo no, para dejar visible el aviso legal de Apple; así
            // tampoco cuenta el teclado, que cambiaría la zona al escribir.
            .ignoresSafeArea(edges: .bottom)
            .onMapCameraChange(frequency: .onEnd) { context in
                // El botón de ubicación mueve el mapa sin avisar: también es una elección del usuario.
                let byUser = vm.cameraPosition.positionedByUser || vm.cameraPosition.followsUserLocation
                vm.onCameraSettled(context.region, camera: context.camera, byUser: byUser)
            }
            .onChange(of: vm.selectedPlaceID) {
                vm.showSelectedPlace()
            }

            VStack(spacing: 10) {
                topControls
                Spacer()
                bottomContent
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
            .animation(.easeInOut(duration: 0.25), value: vm.showsSearchButton)
            .animation(.easeInOut(duration: 0.35), value: vm.selectedPlaceID)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .mapScope(mapScope)
        // Más grande, los controles taparían los marcadores. La lista muestra lo mismo sin este límite.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    // MARK: - Controles

    private var topControls: some View {
        VStack(spacing: 10) {
            // Con letra de accesibilidad no caben uno al lado del otro.
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout())
            layout {
                if let resultsText { GlassChip(text: resultsText) }

                if !typeSize.isAccessibilitySize { Spacer() }

                chipButton(GlassChip(text: "explore.view_list", iconName: "ic_list_lines")) { onListButtonTap?() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if vm.showsNoMatches {
                GlassChip(text: "explore.no_matches")
                if vm.offersSearchEverywhere {
                    chipButton(GlassChip(text: "explore.search_everywhere", iconName: "outline_search_24")) {
                        vm.searchEverywhere()
                    }
                }
            }

            ZStack {
                if vm.showsSearchButton {
                    chipButton(GlassChip(text: "explore.search_area", iconName: "outline_search_24")) {
                        vm.searchVisibleArea()
                    }
                    .transition(.opacity)
                }

                if vm.locationStatus.isAuthorized {
                    MapUserLocationButton(scope: mapScope)
                        .buttonBorderShape(.circle)
                        .glassEffect(.regular.tint(Color.roomie.cardGlass).interactive(), in: .circle)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
        }
        .padding(.top, 8)
    }

    /// Nil si no hay nada que contar.
    private var resultsText: LocalizedText? {
        if vm.isSearching { return "explore.searching" }
        if vm.showsEmptyMap { return nil }
        if vm.showsCities, !vm.showsError {
            return LocalizedText("explore.cities_in_view \(vm.visibleCities.count)" as LocalizedStringKey)
        }
        let count = vm.filteredProperties.count
        return count == 0 ? nil : LocalizedText("explore.rooms_in_area \(count)" as LocalizedStringKey)
    }

    /// El chip mide menos de 44 de alto: la zona táctil la pone el botón.
    private func chipButton(_ chip: GlassChip, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            chip
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func cityButton(_ city: CityPlaces) -> some View {
        chipButton(GlassChip(text: "\(city.city) · \(city.listingsCount)", iconName: "outline_location_on_24")) {
            vm.selectCity(city)
        }
        .accessibilityLabel("explore.city_rooms \(city.city) \(city.listingsCount)")
    }

    @ViewBuilder
    private var bottomContent: some View {
        if vm.showsError {
            VStack(spacing: 8) {
                GlassChip(text: "explore.search_failed")
                chipButton(GlassChip(text: "common.retry", systemIcon: "arrow.clockwise")) { vm.retry() }
            }
        } else if vm.showsEmptyMap {
            GlassChip(text: "explore.empty_area")
        }

        if let selected = vm.selectedListing {
            ExploreListingCard(item: selected.cardItem) {
                onCardTap?(selected.id.orEmpty)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if vm.showsLocationButton {
            chipButton(GlassChip(text: "explore.enable_location", systemIcon: "location.fill")) { vm.enableLocation() }
        }
    }
}
