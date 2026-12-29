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
        case .services: return L10n.string("payments.tab.services")
        case .incidents: return L10n.string("payments.tab.incidents")
        }
    }
}

/// Pantalla principal de Pagos con selector tipo píldora (Servicios / Incidentes) y listados scrolleables.
/// Equivalente en SwiftUI al composable `PaymentsScreen` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct PaymentsScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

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
        
            HStack(spacing: 0) {
                ForEach(PaymentsDestination.allCases) { destination in
                    let isSelected = vm.section == destination

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            vm.section = destination
                        }
                    } label: {

                        Text(destination.label)
                            .roomieFont(.bodyStrong)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .foregroundStyle(isSelected ? Color.white : Color.roomie.pine)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                            .background(
                                isSelected
                                    ? RoundedRectangle(cornerRadius: 100, style: .continuous)
                                        .fill(Color.roomie.pineFill)
                                    : nil
                            )
                            .contentShape(Rectangle())

                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.roomie.sand)
            )
            .zIndex(1)

            Group {
                switch vm.section {
                case .services:
                    PaymentsServicesTab()
                case .incidents:
                    PaymentsIncidents()
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)



        }
        .scrollIndicators(.hidden)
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
        case .review, .incident: [.large]
        default: [.medium, .large]
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        PaymentsScreen()
            .environment(NavigationRouter())
            .environment(PaymentsViewModel())
    }
}
