//
//  ExploreList.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Lista de propiedades recomendadas y barra de búsqueda para la pantalla de exploración.
/// Equivalente en SwiftUI al composable `ExploreList` de Jetpack Compose (`ui.components.explore`).
public struct ExploreList: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @EnvironmentObject public var vm : ExploreTabViewModel
    @State public var startup : StartupViewModel =  StartupViewModel()

 
    public var onMapTap: (() -> Void)?
    public var onCardTap: ((String) -> Void)?

    public init(
        onMapTap: (() -> Void)? = nil,
        onCardTap: ((String) -> Void)? = nil
    ) {
        self.onMapTap = onMapTap
        self.onCardTap = onCardTap
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Buscador con icono
            InputWithIcon(
                placeHolder: "explore.search_placeholder",
                iconName: "outline_search_24"
            )

            // Cabecera: Conteo de habitaciones y botón para ver mapa
            HStack(alignment: .center) {
                Text("explore.rooms_in_area \(vm.properties.count)")
                    .font(.dmSans(.extraBold, size: 13))
                    .tracking(0.65)
                    .lineSpacing(19.5 - 13)
                    .foregroundStyle(Color.roomie.mute)

                Spacer()

                PublishAdd(
                    text: L10n.string("explore.view_map"),
                    iconName: "ic_explore"
                ) {
                    if let onMapTap {
                        onMapTap()
                    }
                }
            }

            // Lista desplazable con banner de inicio de sesión y tarjetas de habitaciones
            ScrollView {
                LazyVStack(spacing: 10) {
                    
                    if startup.userRole == .new {
                        // Opción de inicio de sesión
                        
                        SettingOptionItem(
                            title: "explore.login_banner_title",
                            subtitle: "explore.login_banner_subtitle",
                            iconName: "lock_white",
                            titleColor: Color.roomie.ink,
                            iconBackground: Color.roomie.pine,
                            iconTint: Color.roomie.pineContainer,
                            rightIcon: Image("outline_chevron_right_24")
                        ) {
                            router?.navigate(to:  OnboardingRoute.Login)
                        }
                    }
                    if vm.showsEmptyMessage {
                        Text("explore.empty_area")
                            .font(.dmSans(.regular, size: 14))
                            .foregroundStyle(Color.roomie.mute)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 40)
                    } else if vm.searchFailed {
                        VStack(spacing: 12) {
                            Text("explore.search_failed")
                                .font(.dmSans(.regular, size: 14))
                                .foregroundStyle(Color.roomie.mute)
                                .multilineTextAlignment(.center)
                            Button("common.retry") { vm.retry() }
                                .tint(Color.roomie.pine)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                    // Lista de tarjetas de publicaciones
                    ForEach(vm.properties) { item in
                        MapListingCard(item:
                        
                                         ListingCardItem(
                                            title: item.name.orEmpty,
                                            location: item.zone.orEmpty,
                                            price: "\(item.price.orZero)",
                                            roommateCount: "\(item.roomsCount.orZero)",
                                            description: item.description.orEmpty,
                                            photoName: item.coverPhotoUrl.orDefaul("listing_placeholder_large")
                                        )
                        
                        
                        
                        ) {
                            if let onCardTap {
                                onCardTap(item.id.orEmpty)
                            }
                        }
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        ExploreList()
    }
}
