//
//  EventItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Elemento de tarjeta que representa un evento en el planificador con badge de fecha y botón para eliminar opcional.
/// Equivalente en SwiftUI al composable `EventItem` de Jetpack Compose (`ui.components.planner.items`).
public struct EventItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    /// Fecha SQL, `yyyy-MM-dd`.
    public var date: String
    public var title: String
    public var time: String
    public var readOnly: Bool
    public var onTap: (() -> Void)?

    public init(
        date: String,
        title: String,
        time: String,
        readOnly: Bool = false,
        onTap: (() -> Void)? = nil
    ) {
        self.date = date
        self.title = title
        self.time = time
        self.readOnly = readOnly
        self.onTap = onTap
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                // Badge con la fecha
                VStack(spacing: 0) {
                    Text(date.sqlDayNumber)
                        .roomieFont(.heading)
                    Text(date.sqlShortMonth)
                        // Antes de `roomieFont`, que si no lo anula.
                        .textCase(.uppercase)
                        .roomieFont(.captionStrong)
                }
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(Color.roomie.onPineContainer)
                .padding(4)
                .frame(minWidth: 48, minHeight: 48)
                .background(Color.roomie.pineContainer, in: RoomieShapes.small)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(date.shortSQLDate)

                // Textos del evento
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    Text(time)
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Botón para eliminar
                if !readOnly {
                    Button {
                        onTap?()
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(Color.roomie.pine)
                            .frame(width: 17, height: 17)
                            .padding(1)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("planner.events.delete"))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .flatRow()
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 12) {
            EventItem(date: "2027-07-12", title: "Cena de roomies", time: "20:00")
            EventItem(date: "2027-07-12", title: "Cena de roomies", time: "20:00", readOnly: true)
        }
        .padding()
    }
}
