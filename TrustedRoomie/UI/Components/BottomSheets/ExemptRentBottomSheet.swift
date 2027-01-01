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
            choice(
                "bottomsheet.exempt.person",
                vm.exemptablePeople.map { (id: $0.userId, text: $0.displayName) },
                selection: $vm.draftPersonId
            )

            if let person = vm.draftPersonId {
                choice(
                    "bottomsheet.exempt.month",
                    vm.exemptableMonths(of: person).map { (id: $0, text: $0.rentMonthName) },
                    selection: $vm.draftMonth
                )
            }

            PaymentSheetNote(text: L10n.string("bottomsheet.exempt.note"), systemIcon: "info.circle")
        }
        // Cada persona tiene sus propios meses.
        .onChange(of: vm.draftPersonId) { vm.draftMonth = nil }
    }

    private func choice(
        _ label: LocalizedStringKey, _ options: [(id: String, text: String)], selection: Binding<String?>
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .roomieFont(.captionStrong)
                .foregroundStyle(Color.roomie.mute)

            WrappingHStack(verticalSpacing: 0) {
                ForEach(options, id: \.id) { option in
                    ToggleChip(
                        isSelected: Binding(
                            get: { selection.wrappedValue == option.id },
                            set: { if $0 { selection.wrappedValue = option.id } }
                        ),
                        text: option.text
                    )
                }
            }
        }
    }
}

#Preview {
    ExemptRentBottomSheet(vm: .preview(.leaseholder))
}
