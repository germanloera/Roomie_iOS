import SwiftUI

/// Fila de una lista plana: título, subtítulo y contenido opcional a los lados. Con acción, toda la fila lleva a otra pantalla.
struct FlatRow<Leading: View, Detail: View>: View {
    let title: String
    let subtitle: String
    let showsChevron: Bool
    let action: (() -> Void)?
    let leading: Leading
    let detail: Detail

    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        title: String,
        subtitle: String = "",
        showsChevron: Bool = true,
        action: (() -> Void)? = nil,
        @ViewBuilder leading: () -> Leading = { EmptyView() },
        @ViewBuilder detail: () -> Detail = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.showsChevron = showsChevron
        self.action = action
        self.leading = leading()
        self.detail = detail()
    }

    var body: some View {
        if let action {
            Button(action: action) { row.contentShape(Rectangle()) }
                .buttonStyle(.plain)
        } else {
            row
        }
    }

    private var row: some View {
        // Con letra de accesibilidad el detalle no cabe al lado del título.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))

        return HStack(spacing: 12) {
            leading

            layout {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                            // Sin esto, con letra de accesibilidad se corta aunque haya alto para dos líneas.
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)

                detail
            }

            if showsChevron && action != nil { RowChevron() }
        }
        .flatRow()
    }
}

/// Indica que la fila lleva a otra pantalla.
struct RowChevron: View {
    var color = Color.roomie.mute

    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 0) {
        FlatRow(title: "Internet", subtitle: "Vence 12 jul") {} detail: {
            Text(verbatim: "$599").roomieFont(.bodyStrong)
        }
        FlatRow(title: "Mariana", subtitle: "Debe $599", showsChevron: false) {} leading: {
            InitialsAvatar(initials: "M", size: 40)
        } detail: {
            GreenChip(text: "Al corriente")
        }
        FlatRow(title: "Administrar anuncios") {}
    }
    .padding()
    .bg()
}
