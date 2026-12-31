//
//  SharedPaymentBottomSheet.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// El titular captura un gasto y ve cuánto le toca a cada quien.
/// Equivalente en SwiftUI al composable `SharedPaymentBottomSheet` de Jetpack Compose (`ui.components.botttom_sheets`).
struct SharedPaymentBottomSheet: View {
    @Bindable var vm: PaymentsViewModel

    var body: some View {
        PaymentSheetContent(
            title: L10n.string("bottomsheet.shared_payment.title"),
            action: "bottomsheet.shared_payment.submit",
            isEnabled: vm.canCreate,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.createPayment() }
        } content: {
            InputWithLabel(
                label: "bottomsheet.shared_payment.service_label",
                placeHolder: "bottomsheet.shared_payment.service_placeholder",
                text: $vm.draftName
            )

            InputWithLabel(
                label: "bottomsheet.shared_payment.amount_label",
                placeHolder: "1200",
                text: $vm.draftTotal,
                format: .currency()
            )

            FutureDatePicker(label: "bottomsheet.shared_payment.due_date_label", date: $vm.draftDueDate)

            if let splitText {
                PaymentSheetNote(text: splitText, systemIcon: "person.2")
            }
        }
    }

    private var splitText: String? {
        guard vm.hasTenants else { return PaymentError.noTenants.errorDescription }
        guard let split = vm.draftSplit else { return nil }
        let text = L10n.Payments.split(people: split.people, each: amount(split.each))
        return split.titular == split.each ? text : "\(text) \(L10n.Payments.titularPart(amount(split.titular)))"
    }

    private func amount(_ value: Decimal) -> String {
        NSDecimalNumber(decimal: value).doubleValue.currencyText(nil)
    }
}

#Preview {
    SharedPaymentBottomSheet(vm: PaymentsViewModel())
}
