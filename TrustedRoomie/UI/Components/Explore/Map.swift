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
    @Namespace private var mapScope

    private let topPadding: CGFloat
    public var onListButtonTap: (() -> Void)?
    public var onCardTap: ((String) -> Void)?

    public init(
        topPadding: CGFloat = 60,
        onListTap: (() -> Void)? = nil,
        onCardTap: ((String) -> Void)? = nil
    ) {
        self.topPadding = topPadding
        self.onListButtonTap = onListTap
        self.onCardTap = onCardTap
    }

    public var body: some View {
        @Bindable var vm = vm

        ZStack {
            Map(position: $vm.cameraPosition, selection: $vm.selectedPlaceID, scope: mapScope) {
                UserAnnotation()

                ForEach(vm.properties, id: \.id) { item in
                    let place = item.getMapPlace()
                    Marker(place.title, coordinate: place.coordinate).tag(place.id)
                }
            }
            .mapStyle(.standard(elevation: .flat))
            // El botón de ubicación va con los demás controles: aquí quedaría bajo la barra de estado.
            .mapControls {}
            .ignoresSafeArea()
            .onMapCameraChange(frequency: .onEnd) { context in
                vm.onCameraSettled(context.region, byUser: vm.cameraPosition.positionedByUser)
            }
            .onChange(of: vm.selectedPlaceID) {
                showSelectedPlace()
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
    }

    // MARK: - Controles

    private var topControls: some View {
        VStack(spacing: 10) {
            HStack {
                GlassChip(text: resultsText)

                Spacer()

                Button {
                    onListButtonTap?()
                } label: {
                    GlassChip(text: "explore.view_list", iconName: "ic_list_lines")
                }
                .buttonStyle(.plain)
            }

            ZStack {
                if vm.showsSearchButton {
                    Button {
                        vm.searchVisibleArea()
                    } label: {
                        GlassChip(text: "explore.search_area", iconName: "outline_search_24")
                    }
                    .buttonStyle(.plain)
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
        .padding(.top, topPadding)
    }

    private var resultsText: LocalizedText {
        vm.isLoading
            ? "explore.searching"
            : LocalizedText("explore.rooms_in_area \(vm.properties.count)" as LocalizedStringKey)
    }

    @ViewBuilder
    private var bottomContent: some View {
        if vm.searchFailed {
            VStack(spacing: 8) {
                GlassChip(text: "explore.search_failed")
                Button {
                    vm.retry()
                } label: {
                    GlassChip(text: "common.retry", systemIcon: "arrow.clockwise")
                }
                .buttonStyle(.plain)
            }
        } else if vm.showsEmptyMessage {
            GlassChip(text: "explore.empty_area")
        }

        if let selected = vm.selectedListing {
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
                onCardTap?(selected.id.orEmpty)
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if vm.showsLocationButton {
            Button {
                vm.enableLocation()
            } label: {
                GlassChip(text: "explore.enable_location", systemIcon: "location.fill")
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Cámara

    /// Sube el pin seleccionado para que la tarjeta no lo tape.
    private func showSelectedPlace() {
        guard let place = vm.selectedListing?.getMapPlace() else { return }
        let span = vm.visibleRegion?.span ?? MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        let center = CLLocationCoordinate2D(
            latitude: place.coordinate.latitude - span.latitudeDelta * 0.15,
            longitude: place.coordinate.longitude
        )
        withAnimation(.easeInOut) {
            vm.cameraPosition = .region(MKCoordinateRegion(center: center, span: span))
        }
    }
}
