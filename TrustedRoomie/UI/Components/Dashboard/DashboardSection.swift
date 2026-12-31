import SwiftUI

/// Bloque con título, acción opcional y contenido. `emptyText` sustituye al contenido cuando no hay nada que mostrar.
struct DashboardSection<Content: View>: View {
    let title: String
    var actionText: String?
    var action: () -> Void = {}
    var emptyText: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(title)
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)

                if let actionText {
                    Button(action: action) {
                        Text(actionText)
                            .roomieFont(.captionStrong)
                            .foregroundStyle(Color.roomie.pine)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    // "Ver todos" no dice de qué sin ver el título.
                    .accessibilityLabel(Text(verbatim: "\(actionText), \(title)"))
                }
            }
            .frame(minHeight: 44)

            if let emptyText {
                Text(emptyText)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
                    .padding(.bottom, 12)
            } else {
                content
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    VStack(spacing: 12) {
        DashboardSection(title: "Pagos pendientes", actionText: "Ver todos") {
            FlatRow(title: "Internet", subtitle: "Vence 12 jul") {}
        }
        DashboardSection(title: "Próximos eventos", emptyText: "No hay eventos próximos") {}
    }
    .padding()
    .bg()
}
