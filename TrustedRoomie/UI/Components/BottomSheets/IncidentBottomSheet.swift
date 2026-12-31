//
//  IncidentBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// Quien vive en la casa reporta un incidente; los demás reciben un aviso.
struct IncidentBottomSheet: View {
    @Bindable var vm: PaymentsViewModel

    var body: some View {
        PaymentSheetContent(
            title: L10n.string("payments.report_incident"),
            action: "incidents.submit",
            isEnabled: vm.canCreateIncident,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.createIncident() }
        } content: {
            InputWithLabel(
                label: "incidents.title_label",
                placeHolder: "incidents.title_placeholder",
                text: $vm.draftName
            )

            VStack(alignment: .leading, spacing: 8) {
                Text("incidents.category_label")
                    .roomieFont(.captionStrong)
                    .foregroundStyle(Color.roomie.mute)

                WrappingHStack(verticalSpacing: 0) {
                    ForEach(IncidentCategoryEnum.allCases, id: \.self) { category in
                        ToggleChip(
                            isSelected: Binding(
                                get: { vm.draftCategory == category },
                                set: { if $0 { vm.draftCategory = category } }
                            ),
                            text: category.label
                        )
                    }
                }
            }

            InputWithLabel(
                label: "incidents.description_label",
                placeHolder: "incidents.description_placeholder",
                lines: 4,
                text: $vm.draftDescription
            )

            PaymentSheetNote(text: L10n.string("incidents.limits"))
        }
    }
}

#Preview {
    IncidentBottomSheet(vm: PaymentsViewModel())
}
