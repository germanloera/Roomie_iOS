//
//  RentBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// El titular define la renta de la casa y, si alguien paga distinto, su monto.
struct RentBottomSheet: View {
    @Bindable var vm: PaymentsViewModel

    var body: some View {
        PaymentSheetContent(
            title: L10n.string(vm.house.rent == nil ? "rent.set_up" : "rent.edit"),
            action: "bottomsheet.rent.submit",
            isEnabled: vm.canSaveRent,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.saveRent() }
        } content: {
            InputWithLabel(label: "bottomsheet.rent.total", placeHolder: "12000", text: $vm.draftTotal, format: .currency())
            InputWithLabel(
                label: "invitation.payment_day_range",
                text: $vm.draftDueDay,
                format: .number(allowDecimals: false)
            )

            if !vm.tenants.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    PaymentSheetNote(text: L10n.string("bottomsheet.rent.custom_hint"))

                    ForEach(vm.tenants) { tenant in
                        InputWithLabel(
                            label: LocalizedText(tenant.displayName),
                            placeHolder: LocalizedText(vm.draftRent?.each.map(amount) ?? ""),
                            text: Binding(
                                get: { vm.draftRentAmounts[tenant.userId] ?? "" },
                                set: { vm.draftRentAmounts[tenant.userId] = $0 }
                            ),
                            format: .currency()
                        )
                    }
                }
            }

            if let draft = vm.draftRent {
                if draft.unassigned < 0 {
                    FormErrorText(message: PaymentError.rentBelowCustom.errorDescription)
                } else {
                    PaymentSheetNote(text: summary(draft), systemIcon: "person.2")
                }
            }
        }
    }

    private func summary(_ draft: RentDraft) -> String {
        [
            draft.each.map { L10n.Payments.rentEach(amount($0)) },
            vm.house.ownerPaysRent ? L10n.string("rent.includes_you") : nil,
            draft.unassigned > 0 ? L10n.Payments.rentUnassigned(amount(draft.unassigned)) : nil,
            vm.draftRentMonth.map { L10n.Payments.rentStarts($0.rentMonthName) },
            L10n.string("rent.prorated")
        ].compactMap { $0 }.joined(separator: " ")
    }

    private func amount(_ value: Decimal) -> String { NSDecimalNumber(decimal: value).doubleValue.currencyText(nil) }
}

#Preview {
    RentBottomSheet(vm: .preview(.leaseholder))
}
