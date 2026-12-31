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
    @Environment(\.dynamicTypeSize) private var typeSize

    public var initial: String
    public var name: String
    public var sinceDate: String
    public var chipText: String
    public var chipColor: Color
    public var chipTextColor: Color
    public var onChipTap: (() -> Void)?
    /// Acción al tocar toda la fila, que entonces lleva chevron. Si es nil, la fila no es interactiva.
    public var onTap: (() -> Void)?

    public init(
        initial: String = "M",
        name: String = "Diego Fernández",
        sinceDate: String = L10n.Roomies.since(DateOnlyFormat.monthYear("2025-03-01")),
        chipText: String = L10n.string("roomies.chip.review"),
        chipColor: Color = Color.roomie.pineContainer,
        chipTextColor: Color = Color.roomie.onPineContainer,
        onChipTap: (() -> Void)? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self.initial = initial
        self.name = name
        self.sinceDate = sinceDate
        self.chipText = chipText
        self.chipColor = chipColor
        self.chipTextColor = chipTextColor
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
        Chip(text: chipText, color: chipColor, textColor: chipTextColor)
    }

    private var card: some View {
        // Con letra de accesibilidad el chip no cabe al lado del nombre.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 8))

        return HStack(spacing: 8) {
            // Avatar circular con inicial
            InitialsAvatar(initials: initial)

            layout {
                // Nombre y fecha de inicio
                VStack(alignment: .leading, spacing: 0) {
                    Text(name)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    Text(sinceDate)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)

                // Chip de acción, o solo informativo si no tiene acción
                if let onChipTap {
                    Button(action: onChipTap) {
                        // Área táctil de 44 sin que la fila crezca.
                        chip
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -10)
                } else {
                    chip
                }
            }

            if onTap != nil { RowChevron() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .flatRow()
        .contentShape(Rectangle())
        // Un solo elemento, salvo que el chip sea un botón aparte.
        .accessibilityElement(children: onChipTap == nil ? .combine : .contain)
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
