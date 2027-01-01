//
//  PaymentsServicesTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Gastos compartidos de la casa: el saldo, lo que espera al usuario, la renta y cada gasto con sus partes.
/// Equivalente en SwiftUI al composable `PaymentsServicesTab` de Jetpack Compose (`ui.components.payments`).
struct PaymentsServicesTab: View {
    let vm: PaymentsViewModel
    @State private var filter = PaymentFilter.all
    @State private var isConfirming = false
    /// El gasto que se eliminará si se confirma.
    @State private var deletion: SharedPayment?

    var body: some View {
        PaymentsSection(vm: vm, errorText: "payments.load_error") {
            if vm.payments(.all).isEmpty {
                DashboardGrid {
                    rentSection
                    PaymentsEmptyText(text: vm.isTitular ? "payments.empty_titular" : "payments.empty")
                } blocks: {}
            } else {
                let payments = vm.payments(filter)
                DashboardGrid {
                    hero
                    actionsSection
                    rentSection
                    DashboardSection(title: L10n.string("payments.section.expenses")) {
                        FilterChips(filters: PaymentFilter.allCases, selection: $filter, label: \.label)
                    }
                    if payments.isEmpty { PaymentsEmptyText(text: "payments.filter.empty") }
                } blocks: {
                    ForEach(payments) { expense($0) }
                }
            }
        }
        .alert("payments.delete_title", isPresented: $isConfirming, presenting: deletion) { payment in
            Button("common.cancel", role: .cancel) {}
            Button("common.delete", role: .destructive) { Task { await vm.deletePayment(payment) } }
        } message: { payment in
            Text(L10n.Planner.deleteMessage(payment.displayName))
        }
    }

    // MARK: - Saldo

    private var hero: some View {
        let progress = vm.progress
        let hasAmounts = progress.total > 0
        return HeroCard(
            label: L10n.string(vm.isTitular ? "home.overview.collected_this_month" : "home.summary.pending"),
            value: money(vm.isTitular ? progress.paid : progress.pending),
            valueDetail: hasAmounts ? L10n.Payments.ofTotal(money(progress.total)) : nil,
            progress: hasAmounts ? Double(progress.percent) / 100 : nil,
            progressText: L10n.Payments.percentComplete(progress.percent),
            message: L10n.string("payments.valid_rule")
        )
    }

    // MARK: - Por pagar o por confirmar

    @ViewBuilder
    private var actionsSection: some View {
        let shares = vm.sharesToAct
        if !shares.isEmpty {
            let title = L10n.string(vm.isTitular ? "payments.section.to_review" : "payments.section.to_pay")
            DashboardSection(title: "\(title) (\(shares.count))") {
                ForEach(shares) { share in
                    if vm.isTitular { reviewRow(share) } else { payRow(share) }
                }
            }
        }
    }

    private func reviewRow(_ share: SharedPaymentShare) -> some View {
        let name = vm.name(of: share)
        return FlatRow(
            title: name,
            subtitle: "\(paymentName(share)) · \(money(share.amount))",
            leading: { InitialsAvatar(initials: name.initials(), size: 40) },
            detail: { actionButton(share, .review) }
        )
    }

    private func payRow(_ share: SharedPaymentShare) -> some View {
        let payment = vm.payment(of: share)
        let isPastDue = payment?.isPastDue == true
        let date = payment?.dueDate.shortSQLDate ?? ""
        return FlatRow(
            title: paymentName(share),
            subtitle: "\(money(share.amount)) · \(isPastDue ? L10n.Payments.overdueSince(date) : L10n.Home.paymentDue(date))",
            leading: {
                if isPastDue {
                    IconCircle(
                        systemName: "creditcard",
                        tint: Color.roomie.emergencyText,
                        background: Color.roomie.emergencyContainer
                    )
                } else {
                    IconCircle(systemName: "creditcard")
                }
            },
            detail: { actionButton(share, .notify) }
        )
    }

    private func actionButton(_ share: SharedPaymentShare, _ action: ShareAction) -> some View {
        ShareActionButton(action: action, about: about(share)) { vm.open(share) }
    }

    // MARK: - Renta

    @ViewBuilder
    private var rentSection: some View {
        if let rent = vm.house.rent {
            DashboardSection(
                title: L10n.string("rent.title"),
                actionText: vm.isTitular ? L10n.string("common.edit") : nil,
                action: vm.startRent
            ) {
                FlatRow(
                    title: L10n.string("rent.house"),
                    subtitle: L10n.Payments.rentDueDay(rent.dueDay),
                    leading: { IconCircle(systemName: "house") },
                    detail: {
                        Text(money(rent.total))
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(Color.roomie.ink)
                    }
                )
                if let share = vm.ownRentShare {
                    FlatRow(
                        title: paymentName(share),
                        subtitle: "\(money(share.amount)) · \(L10n.Home.paymentDue(vm.payment(of: share)?.dueDate.shortSQLDate ?? ""))",
                        leading: { IconCircle(systemName: "creditcard") },
                        detail: { ShareStatusChip(status: share.status, isExempt: share.isExempt) }
                    )
                }
                if let month = vm.nextAdvanceMonth {
                    FlatRow(
                        title: L10n.Payments.advance(month.rentMonthName),
                        subtitle: L10n.string("rent.advance_hint"),
                        action: { Task { await vm.advanceRent() } },
                        leading: { IconCircle(systemName: "calendar.badge.plus") }
                    )
                    .disabled(vm.isSubmitting)
                }
                if !vm.exemptablePeople.isEmpty {
                    FlatRow(
                        title: L10n.string("rent.exempt"),
                        subtitle: L10n.string("rent.exempt_hint"),
                        action: vm.startExempt,
                        leading: { IconCircle(systemName: "person.badge.minus") }
                    )
                }
                PaymentSheetNote(text: L10n.string("rent.informative"), systemIcon: "info.circle")
                    .padding(.top, 8)
            }
        } else if vm.isTitular {
            DashboardSection(title: L10n.string("rent.title")) {
                FlatRow(
                    title: L10n.string("rent.set_up"),
                    subtitle: L10n.string("rent.set_up_hint"),
                    action: vm.startRent,
                    leading: { IconCircle(systemName: "house") }
                )
            }
        }
    }

    // MARK: - Gastos

    private func expense(_ payment: SharedPayment) -> some View {
        let shares = vm.shares(of: payment)
        let total = money(payment.total(with: shares))
        let due = L10n.Home.paymentDue(payment.dueDate.shortSQLDate)
        let own = vm.ownAmount(of: payment)
        return PaymentPaymentsItem(
            title: payment.displayName,
            dueText: own == nil ? due : "\(due) · \(L10n.Payments.ofTotal(total))",
            amount: own.map(money) ?? total,
            isSettled: vm.isSettled(payment),
            status: vm.status(of: payment)
        ) {
            ForEach(shares) { share in
                PaymentRoomieItem(
                    name: vm.name(of: share),
                    amount: money(share.amount),
                    status: share.status,
                    isExempt: share.isExempt,
                    action: vm.action(for: share),
                    about: about(share),
                    isLast: share.id == shares.last?.id
                ) { vm.open(share) }
            }
            if vm.canDelete(payment) { deleteButton(payment) }
        }
    }

    private func deleteButton(_ payment: SharedPayment) -> some View {
        Button {
            deletion = payment
            isConfirming = true
        } label: {
            Image(systemName: "trash")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(Color.roomie.pine)
                .frame(width: 44, height: 44, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(L10n.string("common.delete")), \(payment.displayName)"))
        .formSubmitState(isEnabled: !vm.isSubmitting, isSubmitting: vm.isSubmitting)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    // MARK: - Ayudas

    private func paymentName(_ share: SharedPaymentShare) -> String { vm.payment(of: share)?.displayName ?? "" }

    /// El titular revisa a varias personas; el inquilino solo avisa lo suyo.
    private func about(_ share: SharedPaymentShare) -> String {
        vm.isTitular ? "\(vm.name(of: share)), \(paymentName(share))" : paymentName(share)
    }

    private func money(_ amount: Double) -> String { amount.currencyText(nil) }
}
