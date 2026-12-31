import SwiftUI

/// Tarjeta principal a todo el ancho y, debajo, los bloques en una columna, o en dos cuando hay ancho (horizontal, iPad).
struct DashboardGrid<Hero: View, Blocks: View>: View {
    @ViewBuilder let hero: Hero
    @ViewBuilder let blocks: Blocks

    var body: some View {
        VStack(spacing: ShortestColumnLayout.spacing) {
            hero

            ShortestColumnLayout {
                Group(subviews: blocks) { subviews in
                    ForEach(Array(subviews.enumerated()), id: \.element.id) { index, block in
                        block
                            // En dos columnas, VoiceOver iría por posición y no por importancia.
                            .accessibilityElement(children: .contain)
                            .accessibilitySortPriority(-Double(index))
                    }
                }
            }
            .accessibilityElement(children: .contain)
        }
        .padding(.bottom, 24)
    }
}

/// Pone cada bloque en la columna más corta, sin huecos. `LazyVGrid` alinea por filas y los deja.
private struct ShortestColumnLayout: Layout {
    static let spacing: CGFloat = 12
    private static let columnSpacing: CGFloat = 24
    private static let minColumnWidth: CGFloat = 300

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? Self.minColumnWidth
        return CGSize(width: width, height: frames(width: width, subviews: subviews).map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(width: bounds.width, subviews: subviews)) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                // Sin altura: si se propone la exacta, se reparte entre las filas y recorta las de dos renglones.
                proposal: ProposedViewSize(width: frame.width, height: nil)
            )
        }
    }

    private func frames(width: CGFloat, subviews: Subviews) -> [CGRect] {
        let isWide = width >= Self.minColumnWidth * 2 + Self.columnSpacing
        let columnWidth = isWide ? (width - Self.columnSpacing) / 2 : width
        var bottoms: [CGFloat] = isWide ? [0, 0] : [0]

        return subviews.map { subview in
            let column = bottoms[0] <= bottoms[bottoms.count - 1] ? 0 : 1
            let height = subview.sizeThatFits(ProposedViewSize(width: columnWidth, height: nil)).height
            let y = bottoms[column] == 0 ? 0 : bottoms[column] + Self.spacing
            bottoms[column] = y + height
            return CGRect(x: column == 0 ? 0 : columnWidth + Self.columnSpacing, y: y, width: columnWidth, height: height)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    ScrollView {
        DashboardGrid {
            HeroCard(label: "Tu saldo pendiente", value: "$450", actionText: "Ir a pagar") {}
        } blocks: {
            AttentionCard(title: "1 pago vencido", detail: "Internet", systemIcon: "creditcard", tone: .urgent) {}
            AttentionCard(title: "1 incidente abierto", detail: "Cristal roto", systemIcon: "checkmark.shield") {}
            DashboardSection(title: "Pagos pendientes", actionText: "Ver todos") {
                FlatRow(title: "Internet", subtitle: "Vence 12 jul") {}
                FlatRow(title: "Agua", subtitle: "Vence 15 jul") {}
            }
            DashboardSection(title: "Tareas del piso", emptyText: "No hay tareas pendientes.") {}
            DashboardSection(title: "Próximos eventos", emptyText: "No hay eventos próximos") {}
        }
    }
    .padding(.horizontal, 20)
    .bg()
}
