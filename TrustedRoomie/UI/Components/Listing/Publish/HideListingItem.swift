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
    /// Se guarda con el resto del formulario.
    @Binding var status: ListingStatusEnum
    /// Sin lugares libres no aparece en Explorar, aunque el titular lo deje visible.
    var isFull = false

    private var isHidden: Bool { status == .oculto }

    public var body: some View {
        SwitchItem(
            title: isHidden ? "listing.visibility.hidden_title" : "listing.visibility.title",
            subtitle: isHidden ? "listing.visibility.hidden_subtitle" : isFull ? "listing.visibility.full_subtitle" : "listing.visibility.subtitle",
            isOn: Binding(get: { !isHidden }, set: { status = $0 ? .disponible : .oculto })
        )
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
