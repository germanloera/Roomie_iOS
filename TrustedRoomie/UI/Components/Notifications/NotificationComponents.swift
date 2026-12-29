//
//  NotificationComponents.swift
//  TrustedRoomie
//

import SwiftUI

/// Icono circular de un aviso, igual en la bandeja y en el banner.
struct NotificationIcon: View {
    var name: String

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 20, height: 20)
            .foregroundStyle(Color.roomie.pine)
            .frame(width: 40, height: 40)
            .background(Circle().fill(Color.roomie.pineContainer))
            .accessibilityHidden(true)
    }
}

/// Título y detalle de un aviso.
struct NotificationText: View {
    var title: String
    var subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title)
                .roomieFont(.bodyStrong)
                .foregroundStyle(Color.roomie.ink)
                .lineLimit(1)

            if !subtitle.isEmpty {
                Text(verbatim: subtitle)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Aviso que baja desde arriba con la app abierta.
struct NotificationBanner: View {
    var message: PushMessage
    var onTap: () -> Void = {}

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                NotificationIcon(name: message.kind.spec.icon)
                NotificationText(title: message.title, subtitle: message.subtitle)
            }
            .padding(16)
            .background(Color.roomie.card, in: shape)
            .overlay(shape.stroke(Color.roomie.line, lineWidth: 1))
            .contentShape(shape)
            .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
    }
}

/// Contador de no leídas. Con 0 no muestra nada.
struct UnreadBadge: View {
    var count: Int

    var body: some View {
        if count > 0 {
            Text(verbatim: count > 9 ? "9+" : "\(count)")
                .roomieFont(.captionStrong)
                .foregroundStyle(.white)
                .dynamicTypeSize(...DynamicTypeSize.large) // si crece tapa la campana
                .padding(.horizontal, 4)
                .frame(minWidth: 18, minHeight: 18)
                .background(Capsule().fill(Color.roomie.clayFill))
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        NotificationBanner(message: PushMessage(kind: .pay, title: "Pago por confirmar", subtitle: "Luz · $450.00"))
        UnreadBadge(count: 3)
        UnreadBadge(count: 12)
    }
    .padding()
}
