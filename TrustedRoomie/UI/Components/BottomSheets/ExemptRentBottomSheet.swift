//
//  ExemptRentBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// El titular exenta a alguien de la renta de un mes. No se puede deshacer.
struct ExemptRentBottomSheet: View {
    @Bindable var vm: PaymentsViewModel

    var body: some View {
        PaymentSheetContent(
            title: L10n.string("rent.exempt"),
            action: "bottomsheet.exempt.submit",
            isEnabled: vm.canExempt,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.exemptRent() }
        } content: {
            DropdownInputWithLabel(
                label: L10n.string("bottomsheet.exempt.person"),
                options: vm.exemptablePeople.map { DropdownOption(id: $0.userId, value: $0.userId, label: $0.displayName) },
                selectedValue: $vm.draftPersonId
            )

            if let person = vm.draftPersonId {
                DropdownInputWithLabel(
                    label: L10n.string("bottomsheet.exempt.month"),
                    options: vm.exemptableMonths(of: person).map {
                        DropdownOption(id: $0, value: $0, label: $0.rentMonthName)
                    },
                    selectedValue: $vm.draftMonth
                )
                // Cada persona tiene sus propios meses.
                .id(person)
            }

            PaymentSheetNote(text: L10n.string("bottomsheet.exempt.note"), systemIcon: "info.circle")
        }
        .onChange(of: vm.draftPersonId) { vm.draftMonth = nil }
    }
}

#Preview {
    ExemptRentBottomSheet(vm: .preview(.leaseholder))
}
