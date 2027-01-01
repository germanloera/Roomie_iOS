//
//  PaymentsScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Destinos o subpestañas de navegación en la pantalla de Pagos.
public enum PaymentsDestination: Int, CaseIterable, Identifiable, Sendable {
    case services = 0
    case incidents = 1

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .services: return L10n.string("navigation.tab.payments")
        case .incidents: return L10n.string("payments.tab.incidents")
        }
    }
}

/// Pantalla principal de Pagos con pestañas (Pagos / Incidentes) y listados scrolleables.
/// Equivalente en SwiftUI al composable `PaymentsScreen` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct PaymentsScreen: View {
    @Environment(PaymentsViewModel.self) private var vm: PaymentsViewModel?

    public var id: Int = -1

    public init(id: Int = -1) {
        self.id = id
    }

    public var body: some View {
        if let vm {
            content(vm: vm)
        }
    }

    private func content(vm: PaymentsViewModel) -> some View {
        @Bindable var vm = vm

        return VStack(alignment: .leading, spacing: 0) {
            HomeTabHeader(
                id: id,
                addLabel: vm.section == .services ? "payments.new_shared_expense" : "payments.report_incident",
                onAdd: addAction(vm)
            )

            UnderlineTabs(tabs: PaymentsDestination.allCases, selection: $vm.section, label: \.label, stacksIfNeeded: true) { section in
                section == .services
                    ? vm.payments(.pending).count
                    : vm.house.incidents.count { $0.status == .abierto }
            }

            switch vm.section {
            case .services: PaymentsServicesTab(vm: vm)
            case .incidents: PaymentsIncidents(vm: vm)
            }
        }
        .errorAlert($vm.errorMessage)
        .roomieSheet(
            item: Binding(get: { vm.sheet }, set: { if $0 == nil { vm.closeSheet() } }),
            detents: detents(for: vm.sheet)
        ) { sheet in
            switch sheet {
            case .create: SharedPaymentBottomSheet(vm: vm)
            case .notify(let share): NotifyPaymentBottomSheet(vm: vm, share: share)
            case .review(let share): ReviewPaymentBottomSheet(vm: vm, share: share)
            case .incident: IncidentBottomSheet(vm: vm)
            case .resolve(let incident): ResolveIncidentBottomSheet(vm: vm, incident: incident)
            case .rent: RentBottomSheet(vm: vm)
            case .exempt: ExemptRentBottomSheet(vm: vm)
            case .settle(let share): SettleShareBottomSheet(vm: vm, share: share)
            }
        }
    }

    /// El "+" crea lo de la sección visible; nil si el usuario no puede crearlo.
    private func addAction(_ vm: PaymentsViewModel) -> (() -> Void)? {
        switch vm.section {
        case .services: return vm.isTitular ? { vm.startPayment() } : nil
        case .incidents: return vm.canReport ? { vm.startIncident() } : nil
        }
    }

    /// Las hojas altas abren completas para no esconder los botones.
    private func detents(for sheet: PaymentSheet?) -> Set<PresentationDetent> {
        switch sheet {
        case .review, .incident, .rent, .exempt: [.large]
        default: [.medium, .large]
        }
    }
}

#if DEBUG
/// Los estados que una cuenta real rara vez muestra.
struct PaymentsPreview: View {
    let vm: PaymentsViewModel

    var body: some View {
        PaymentsScreen(id: HomeTabsTenantLeaseholder.payments.id)
            .screenFrame()
            .bg()
            .environment(vm)
    }
}

#Preview("Titular") { PaymentsPreview(vm: .preview(.leaseholder)) }
#Preview("Inquilino") { PaymentsPreview(vm: .preview(.tenant)) }
#Preview("Incidentes") { PaymentsPreview(vm: .preview(.tenant, section: .incidents)) }
#Preview("Primera carga") { PaymentsPreview(vm: .preview(nil)) }
#Preview("Error") { PaymentsPreview(vm: .preview(.leaseholder, loadFailed: true)) }
#Preview("Error en la primera carga") { PaymentsPreview(vm: .preview(nil, section: .incidents, loadFailed: true)) }
#Preview("Sin gastos") { PaymentsPreview(vm: .preview(.leaseholder, isEmpty: true)) }
#Preview("Sin incidentes") { PaymentsPreview(vm: .preview(.tenant, section: .incidents, isEmpty: true)) }
#endif
