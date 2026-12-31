import SwiftUI

/// Ícono decorativo en un círculo, al inicio de una fila.
struct IconCircle: View {
    let systemName: String
    var size: CGFloat = 40
    var tint = Color.roomie.pine
    var background = Color.roomie.pineContainer

    var body: some View {
        Image(systemName: systemName)
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.45, height: size * 0.45)
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(background, in: .circle)
            .accessibilityHidden(true)
    }
}
