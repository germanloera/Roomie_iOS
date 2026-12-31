import SwiftUI

/// Aviso que lleva a donde se resuelve. El texto dice qué pasa: el color solo lo refuerza.
struct AttentionCard: View {
    enum Tone { case urgent, notice }

    let title: String
    var detail: String = ""
    let systemIcon: String
    var tone = Tone.notice
    let action: () -> Void

    private var isUrgent: Bool { tone == .urgent }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .foregroundStyle(isUrgent ? Color.roomie.emergencyText : Color.roomie.clay)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(isUrgent ? Color.roomie.emergencyText : Color.roomie.ink)

                    if !detail.isEmpty {
                        Text(detail)
                            .roomieFont(.caption)
                            .foregroundStyle(isUrgent ? Color.roomie.emergencyText : Color.roomie.mute)
                            .lineLimit(2)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

                RowChevron(color: isUrgent ? Color.roomie.emergencyText : Color.roomie.mute)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(minHeight: 56)
            .background(isUrgent ? Color.roomie.emergencyContainer : Color.roomie.card, in: RoomieShapes.medium)
            .overlay {
                RoomieShapes.medium
                    .strokeBorder(isUrgent ? Color.roomie.emergencyText.opacity(0.3) : Color.roomie.line, lineWidth: 1)
            }
            .contentShape(RoomieShapes.medium)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 12) {
        AttentionCard(title: "2 pagos vencidos", detail: "Internet, Agua", systemIcon: "creditcard", tone: .urgent) {}
        AttentionCard(title: "1 incidente abierto", detail: "Cristal roto", systemIcon: "checkmark.shield") {}
    }
    .padding()
    .bg()
}
