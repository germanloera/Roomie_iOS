//
//  RoomieListItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Elemento de tarjeta que representa un roomie en la lista de compañeros de vivienda con avatar, nombre, antigüedad y chip de reseña.
/// Equivalente en SwiftUI al composable `RoomieListItem` de Jetpack Compose (`ui.components.roomies`).
public struct RoomieListItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var initial: String
    public var name: String
    public var sinceDate: String
    public var chipText: String
    public var onChipTap: (() -> Void)?
    /// Acción al tocar toda la tarjeta. Si es nil, la fila no es interactiva.
    public var onTap: (() -> Void)?

    public init(
        initial: String = "M",
        name: String = "Diego Fernández",
        sinceDate: String = L10n.Roomies.since(DateOnlyFormat.monthYear("2025-03-01")),
        chipText: String = L10n.string("roomies.chip.review"),
        onChipTap: (() -> Void)? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self.initial = initial
        self.name = name
        self.sinceDate = sinceDate
        self.chipText = chipText
        self.onChipTap = onChipTap
        self.onTap = onTap
    }

    public var body: some View {
        if let onTap {
            Button(action: onTap) { card }
                .buttonStyle(.plain)
        } else {
            card
        }
    }

    private var chip: some View {
        Chip(
            text: chipText,
            color: Color.roomie.pineContainer,
            textColor: Color.roomie.onPineContainer
        )
    }

    private var card: some View {
        BaseCard {
            HStack(alignment: .center, spacing: 8) {
                // Avatar circular con inicial
                InitialsAvatar(initials: initial)

                // Nombre y fecha de inicio
                VStack(alignment: .leading, spacing: 0) {
                    Text(name)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    Text(sinceDate)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Chip de acción, o solo informativo si no tiene acción
                if let onChipTap {
                    Button(action: onChipTap) { chip }
                        .buttonStyle(.plain)
                } else {
                    chip
                }
            }
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            RoomieListItem()
        }
        .padding()
    }
}
