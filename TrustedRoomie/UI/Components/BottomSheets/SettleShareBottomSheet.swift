//
//  SettleShareBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// Confirma que se cierra lo que quedó debiendo alguien que ya no vive en la casa.
struct SettleShareBottomSheet: View {
    let vm: PaymentsViewModel
    let share: SharedPaymentShare

    var body: some View {
        PaymentSheetContent(
            title: L10n.string("payments.settle"),
            action: "payments.settle",
            isEnabled: true,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.settleShare() }
        } content: {
            Text(L10n.Payments.settleMessage(vm.name(of: share), share.amount.currencyText(nil)))
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.ink)
        }
    }
}

#Preview {
    SettleShareBottomSheet(vm: PaymentsViewModel(), share: SharedPaymentShare(id: "1", amount: 450))
}
