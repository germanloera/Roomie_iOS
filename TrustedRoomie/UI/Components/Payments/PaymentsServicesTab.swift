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
    @State private var filter = PaymentFilter.all

    public init() {}

    public var body: some View {
        if let vm {
            content(vm: vm)
        }
    }

    private func content(vm: PaymentsViewModel) -> some View {
        ScrollView(.vertical) {
            LazyVStack(alignment: .leading, spacing: 0) {
                if vm.loadFailed {
                    Text("payments.load_error")
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.destructive)
                    BaseSimpleButton(text: "common.retry") { reload(vm) }
                } else if !vm.hasLoaded {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                } else if vm.house.payments.isEmpty {
                    Text(vm.isTitular ? "payments.empty_titular" : "payments.empty")
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                }

                if !vm.house.payments.isEmpty {
                    PaymentSummaryView(summary: vm.summary)

                    let toReview = vm.sharesToReview
                    if !toReview.isEmpty {
                        RoomieSectionHeader(text: "payments.section.to_review")
                        ForEach(toReview) { share in
                            PaymentRoomieItem(
                                name: vm.name(of: share),
                                amount: [vm.payment(of: share)?.name, share.amount.currencyText(nil)]
                                    .compactMap { $0 }.joined(separator: " · "),
                                status: share.status,
                                action: .review
                            ) { vm.open(share) }
                        }
                    }

                    RoomieSectionHeader(text: "payments.section.expenses")
                    FilterChips(filters: PaymentFilter.allCases, selection: $filter, label: \.label)

                    let payments = vm.payments(filter)
                    if payments.isEmpty {
                        Text("payments.filter.empty")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                            .padding(.vertical, 12)
                    }
                    ForEach(payments) { payment in
                        card(payment, vm: vm)
                    }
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
        .onAppear { reload(vm) }
        .onChange(of: scenePhase) { _, phase in
            // La otra persona pudo pagar o validar mientras la app estaba en segundo plano.
            if phase == .active { reload(vm) }
        }
    }

    private func reload(_ vm: PaymentsViewModel) {
        guard !vm.isLoading else { return }
        Task { await vm.refresh() }
    }

    private func card(_ payment: SharedPayment, vm: PaymentsViewModel) -> some View {
        let shares = vm.shares(of: payment)
        func entry(_ share: SharedPaymentShare) -> RoomiePaymentEntry {
            RoomiePaymentEntry(
                id: share.id,
                name: vm.name(of: share),
                amount: share.amount.currencyText(nil),
                status: share.status,
                action: vm.action(for: share)
            )
        }
        return PaymentPaymentsItem(
            title: payment.name,
            dueDate: L10n.Home.paymentDue(payment.dueDate.shortSQLDate),
            totalAmount: payment.totalAmount.currencyText(nil),
            ownEntry: vm.isTitular ? nil : vm.ownShare(of: payment).map(entry),
            roomies: shares.map(entry)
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
