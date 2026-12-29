//
//  ProfileSection.swift
//  TrustedRoomie
//

import SwiftUI

/// Sección del perfil: encabezado con acción opcional y su contenido.
struct ProfileSection<Content: View>: View {
    let title: String
    var onEdit: (() -> Void)?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .roomieFont(.section)
                    .foregroundStyle(Color.roomie.mute)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                if let onEdit {
                    Button("common.edit", action: onEdit)
                        .roomieFont(.captionStrong)
                        .foregroundStyle(Color.roomie.pine)
                }
            }
            .padding(.horizontal, 4)

            content
        }
    }
}

/// `BaseCard` con el borde fino del perfil.
struct ProfileCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        BaseCard { content }
            .overlay {
                RoomieShapes.large.stroke(Color.roomie.cardBorder, lineWidth: 1)
            }
    }
}

/// Icono en recuadro con título y subtítulo.
struct ProfileRow: View {
    let icon: Image
    let title: String
    var subtitle = ""
    var tileColor = Color.roomie.pineContainer
    var iconColor = Color.roomie.pine
    var subtitleColor = Color.roomie.mute

    var body: some View {
        HStack(spacing: 12) {
            icon
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 20, height: 20)
                .foregroundStyle(iconColor)
                .frame(width: 44, height: 44)
                .background(tileColor, in: RoomieShapes.medium)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.ink)

                if !subtitle.isEmpty {
                    Text(subtitle)
                        .roomieFont(.caption)
                        .foregroundStyle(subtitleColor)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}
