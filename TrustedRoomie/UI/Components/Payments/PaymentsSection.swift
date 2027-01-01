import SwiftUI

/// Estructura común de Pagos e Incidentes: aviso de error, primera carga y lista que se recarga.
struct PaymentsSection<Content: View>: View {
    let vm: PaymentsViewModel
    let errorText: LocalizedStringKey
    /// Al aparecer un id nuevo, la lista sube al inicio.
    var topIds: Set<String> = []
    @ViewBuilder let content: Content

    @Environment(\.scenePhase) private var scenePhase
    @State private var scroll = ScrollPosition()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Fuera de la lista: ella conserva su posición y el aviso quedaría oculto arriba.
            if vm.loadFailed {
                LoadErrorNotice(text: errorText, spacing: 8) { await vm.refresh() }
                    .disabled(vm.isLoading)
                    // Con letra grande, la lista le quitaría alto y cortaría el texto.
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
            }

            if vm.hasLoaded {
                ScrollView {
                    content.padding(.top, 12)
                }
                .scrollIndicators(.hidden)
                .refreshable {
                    // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                    await Task { await vm.refresh() }.value
                }
                .scrollPosition($scroll)
                .onChange(of: topIds) { old, new in
                    // Entra arriba, y la lista, que conserva su posición, lo dejaría oculto.
                    if !new.isSubset(of: old) { scroll.scrollTo(edge: .top) }
                }
            } else if !vm.loadFailed {
                ScrollView {
                    DashboardSkeleton(loadingText: L10n.string("home.loading"))
                        .padding(.top, 12)
                }
                .scrollDisabled(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear(perform: reload)
        .onChange(of: scenePhase) { _, phase in
            // La otra persona pudo hacer cambios mientras la app estaba en segundo plano.
            if phase == .active { reload() }
        }
    }

    private func reload() {
        guard !vm.isLoading else { return }
        Task { await vm.refresh() }
    }
}

/// Texto que sustituye a una lista sin elementos.
struct PaymentsEmptyText: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text)
            .roomieFont(.body)
            .foregroundStyle(Color.roomie.mute)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
    }
}
