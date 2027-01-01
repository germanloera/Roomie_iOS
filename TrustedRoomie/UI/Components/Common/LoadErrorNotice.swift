import SwiftUI

/// Aviso de que falló una carga, con el botón para reintentar.
struct LoadErrorNotice: View {
    var text: LocalizedStringKey = "common.load_error"
    var spacing: CGFloat = 0
    let onRetry: () async -> Void
    @State private var isRetrying = false

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(text)
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.destructive)
            BaseSimpleButton(text: "common.retry") {
                isRetrying = true
                Task {
                    await onRetry()
                    isRetrying = false
                }
            }
            .formSubmitState(isEnabled: !isRetrying, isSubmitting: isRetrying)
        }
    }
}

#Preview {
    LoadErrorNotice {}
        .padding()
        .bg()
}
