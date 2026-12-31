import SwiftUI

/// El dato principal de una pantalla y, si la tiene, su única acción principal.
struct HeroCard: View {
    let label: String
    let value: String
    var valueDetail: String?
    /// De 0 a 1. Con nil no se pinta la barra.
    var progress: Double?
    var progressText: String?
    var message: String?
    var actionText: String?
    var action: () -> Void = {}

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.homeGreenCardSubtitle)

                // El detalle baja de renglón si no cabe al lado.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { amount }
                    VStack(alignment: .leading, spacing: 0) { amount }
                }
            }
            .accessibilityElement(children: .combine)

            if let progress { bar(progress) }

            if message == nil && actionText == nil {
                EmptyView()
            } else if typeSize >= .xxxLarge {
                // Con letra grande no caben lado a lado.
                messageText
                button(maxWidth: .infinity)
            } else {
                HStack(spacing: 12) {
                    messageText.frame(maxWidth: .infinity, alignment: .leading)
                    // Sin mensaje, el botón conserva su lugar a la derecha.
                    if message == nil { Spacer(minLength: 0) }
                    button().layoutPriority(1)
                }
            }
        }
        .foregroundStyle(Color.roomie.homeGreenCardText)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color.roomie.homeGreenCardBackground, in: RoomieShapes.large)
    }

    @ViewBuilder
    private var amount: some View {
        Text(value)
            .roomieFont(.display)
            .lineLimit(1)
            .minimumScaleFactor(0.5)

        if let valueDetail {
            Text(valueDetail)
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.homeGreenCardSubtitle)
        }
    }

    private func bar(_ progress: Double) -> some View {
        // El texto baja de renglón si no cabe al lado.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { barAndText(progress) }
            VStack(alignment: .leading, spacing: 8) { barAndText(progress) }
        }
    }

    @ViewBuilder
    private func barAndText(_ progress: Double) -> some View {
        Capsule()
            .fill(Color.roomie.homeGreenCardText.opacity(0.2))
            .overlay {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.roomie.homeGreenCardText)
                        .frame(width: proxy.size.width * min(max(progress, 0), 1))
                }
            }
            .frame(minWidth: 60)
            .frame(height: 6)
            .accessibilityHidden(true)

        if let progressText {
            Text(progressText).roomieFont(.captionStrong)
        }
    }

    @ViewBuilder
    private var messageText: some View {
        if let message {
            Text(message)
                .roomieFont(.caption)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func button(maxWidth: CGFloat? = nil) -> some View {
        if let actionText {
            Button(action: action) {
                Text(actionText)
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.homeGreenCardBackground)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .frame(maxWidth: maxWidth, minHeight: 44)
                    .background(Color.roomie.homeGreenCardText, in: .capsule)
                    .contentShape(.capsule)
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        HeroCard(
            label: "Recaudado y validado este mes",
            value: "$3,166.67",
            valueDetail: "de $12,700",
            progress: 0.24,
            progressText: "24%",
            message: "2 pagos esperan tu confirmación",
            actionText: "Revisar"
        ) {}
        HeroCard(label: "Tu saldo pendiente", value: "$0", message: "Estás al corriente", actionText: "Ver pagos") {}
        HeroCard(label: "Recaudado y validado este mes", value: "$0", actionText: "Ver pagos") {}
        HeroCard(label: "Viven en la casa", value: "3 integrantes")
    }
    .padding()
    .bg()
}
