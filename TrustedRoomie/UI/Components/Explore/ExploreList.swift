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
            // Cabecera: Conteo de habitaciones y botón para ver mapa
            HStack(alignment: .center) {
                if vm.isSearching {
                    Text("explore.searching")
                        .roomieFont(.section)
                        .foregroundStyle(Color.roomie.mute)
                } else if !vm.filteredProperties.isEmpty {
                    Text("explore.rooms_in_area \(vm.filteredProperties.count)")
                        .roomieFont(.section)
                        .foregroundStyle(Color.roomie.mute)
                }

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
                            iconBackground: Color.roomie.pineFill,
                            iconTint: .white,
                            rightIcon: Image("outline_chevron_right_24")
                        ) {
                            router?.navigate(to:  OnboardingRoute.Login)
                        }
                    }
                    message

                    // Lista de tarjetas de publicaciones
                    ForEach(vm.filteredProperties) { item in
                        MapListingCard(item: item.cardItem) {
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
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: - Mensajes

    @ViewBuilder
    private var message: some View {
        if vm.isSearching && vm.filteredProperties.isEmpty {
            ProgressView().padding(.vertical, 40)
        } else if vm.showsError {
            messageView("explore.search_failed", icon: "exclamationmark.triangle") {
                PublishAdd(text: L10n.string("common.retry"), systemIcon: "arrow.clockwise") { vm.retry() }
            }
        } else if vm.showsNoMatches {
            messageView("explore.no_matches") {
                if vm.offersSearchEverywhere {
                    PublishAdd(text: L10n.string("explore.search_everywhere"), iconName: "outline_search_24") {
                        vm.searchEverywhere()
                    }
                }
            }
        } else if vm.showsEmptyMessage {
            messageView("explore.empty_area") {}
        } else if vm.showsPrompt {
            messageView("explore.prompt_title", help: "explore.prompt_help") {
                if vm.showsLocationButton {
                    PublishAdd(text: L10n.string("explore.enable_location"), systemIcon: "location.fill") {
                        vm.enableLocation()
                    }
                }
            }
        }
    }

    private func messageView(
        _ title: LocalizedStringKey,
        help: LocalizedStringKey? = nil,
        icon: String = "magnifyingglass",
        @ViewBuilder action: () -> some View
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.roomie.onPineContainer)
                .frame(width: 56, height: 56)
                .background(Color.roomie.pineContainer, in: .circle)
                .accessibilityHidden(true)

            Text(title)
                .roomieFont(.bodyStrong)
                .foregroundStyle(Color.roomie.ink)

            if let help {
                Text(help)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
            }

            action()
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 40)
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        ExploreList()
    }
}
