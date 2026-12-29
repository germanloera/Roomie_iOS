//
//  HideListingItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Componente de tarjeta para alternar la visibilidad de un anuncio publicado.
/// Equivalente en SwiftUI al composable `HideListingItem` de Jetpack Compose (`ui.components.listing.publish`).
public struct HideListingItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    /// Se guarda con el resto del formulario.
    @Binding var status: ListingStatusEnum

    private var isHidden: Bool { status == .oculto }

    public var body: some View {
        BaseListingCardSection(label: "listing.visibility.section") {
            HStack(alignment: .center, spacing: 12) {
                // Icono circular explorador
                ZStack {
                    Circle()
                        .fill(Color.roomie.pineContainer)
                        .frame(width: 40, height: 40)

                    Image("ic_explore")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(Color.roomie.pine)
                }
                .frame(width: 40, height: 40)

                // Textos descriptivos
                VStack(alignment: .leading, spacing: 0) {
                    Text(isHidden ? "listing.visibility.hidden_title" : "listing.visibility.title")
                        .font(.dmSans(.semiBold, size: 16))
                        .lineSpacing(24 - 16)
                        .foregroundStyle(Color.roomie.ink)

                    Text(isHidden ? "listing.visibility.hidden_subtitle" : "listing.visibility.subtitle")
                        .font(.dmSans(.regular, size: 14))
                        .lineSpacing(20 - 14)
                        .foregroundStyle(Color.roomie.mute)
                        .lineLimit(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Chip de acción
                Button {
                    status = isHidden ? .disponible : .oculto
                } label: {
                    Chip(
                        text: L10n.string(isHidden ? "listing.visibility.show" : "listing.visibility.hide"),
                        color: Color.roomie.pineContainer,
                        textColor: Color.roomie.pine
                    )
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack {
            HideListingItem(status: .constant(.disponible))
        }
        .padding()
    }
}
