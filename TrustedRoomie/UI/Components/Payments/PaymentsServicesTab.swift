//
//  PaymentsServicesTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Gastos compartidos de la casa, con la parte de cada roomie.
/// Equivalente en SwiftUI al composable `PaymentsServicesTab` de Jetpack Compose (`ui.components.payments`).
public struct PaymentsServicesTab: View {
    @Environment(PaymentsViewModel.self) private var vm: PaymentsViewModel?
    @Environment(\.scenePhase) private var scenePhase

    public init() {}

    public var body: some View {
        if let vm {
            content(vm: vm)
        }
    }

    private func content(vm: PaymentsViewModel) -> some View {
        @Bindable var vm = vm

        return ScrollView(.vertical) {
            LazyVStack(alignment: .leading, spacing: 10) {
                if vm.isTitular {
                    BaseSimpleButton(text: "payments.new_shared_expense", systemIcon: "plus", onTap: vm.startPayment)
                }

                if vm.loadFailed {
                    Text("payments.load_error")
                        .font(.dmSans(.regular, size: 14))
                        .foregroundStyle(Color.roomie.destructive)
                    BaseSimpleButton(text: "common.retry") { reload(vm) }
                } else if !vm.hasLoaded {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                } else if vm.house.payments.isEmpty {
                    Text(vm.isTitular ? "payments.empty_titular" : "payments.empty")
                        .font(.dmSans(.regular, size: 14))
                        .foregroundStyle(Color.roomie.mute)
                }

                ForEach(vm.house.payments) { payment in
                    card(payment, vm: vm)
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .refreshable {
            // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
            await Task { await vm.refresh() }.value
        }
        .errorAlert($vm.errorMessage)
        .onAppear { reload(vm) }
        .onChange(of: scenePhase) { _, phase in
            // La otra persona pudo pagar o validar mientras la app estaba en segundo plano.
            if phase == .active { reload(vm) }
        }
        .roomieSheet(
            item: Binding(get: { vm.sheet }, set: { if $0 == nil { vm.closeSheet() } }),
            detents: detents(for: vm.sheet)
        ) { sheet in
            switch sheet {
            case .create: SharedPaymentBottomSheet(vm: vm)
            case .notify(let share): NotifyPaymentBottomSheet(vm: vm, share: share)
            case .review(let share): ReviewPaymentBottomSheet(vm: vm, share: share)
            }
        }
    }

    /// Al revisar, la hoja abre completa para que la foto no esconda los botones.
    private func detents(for sheet: PaymentSheet?) -> Set<PresentationDetent> {
        if case .review = sheet { return [.large] }
        return [.medium, .large]
    }

    private func reload(_ vm: PaymentsViewModel) {
        guard !vm.isLoading else { return }
        Task { await vm.refresh() }
    }

    private func card(_ payment: SharedPayment, vm: PaymentsViewModel) -> some View {
        let shares = vm.shares(of: payment)
        return PaymentPaymentsItem(
            title: payment.name,
            dueDate: L10n.Home.paymentDue(payment.dueDate.shortSQLDate),
            totalAmount: payment.totalAmount.currencyText(nil),
            roomies: shares.map { share in
                RoomiePaymentEntry(
                    id: share.id,
                    name: vm.name(of: share),
                    amount: share.amount.currencyText(nil),
                    status: share.status,
                    action: vm.action(for: share)
                )
            }
        ) { entry in
            if let share = shares.first(where: { $0.id == entry.id }) { vm.open(share) }
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        PaymentsServicesTab()
            .padding(.horizontal)
            .environment(PaymentsViewModel())
    }
}
