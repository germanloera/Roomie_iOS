import SwiftUI

/// Silueta del tablero mientras llega la primera carga.
struct DashboardSkeleton: View {
    /// Lo único que lee VoiceOver.
    let loadingText: String

    var body: some View {
        VStack(spacing: 12) {
            block(184)
            block(56)
            HStack(spacing: 0) {
                block(24)
                Color.clear.frame(height: 24)
            }
            ForEach(0..<3, id: \.self) { _ in block(56) }
        }
        .shimmer()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(loadingText)
    }

    private func block(_ height: CGFloat) -> some View {
        RoomieShapes.medium
            .fill(Color.roomie.ink.opacity(0.08))
            .frame(height: height)
    }
}

#Preview {
    DashboardSkeleton(loadingText: "Cargando tu casa")
        .padding()
        .bg()
}
