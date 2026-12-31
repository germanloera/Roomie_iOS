//
//  ResolveIncidentBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// Confirma que un incidente quedó resuelto: aplica a toda la casa y no se puede deshacer.
struct ResolveIncidentBottomSheet: View {
    let vm: PaymentsViewModel
    let incident: Incident

    var body: some View {
        PaymentSheetContent(
            title: L10n.string("incidents.resolve_title"),
            action: "incidents.resolve",
            isEnabled: true,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.resolve(incident) }
        } content: {
            Text("incidents.resolve_message \(incident.title)")
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.ink)
        }
    }
}

#Preview {
    ResolveIncidentBottomSheet(vm: PaymentsViewModel(), incident: Incident(id: "1", title: "Cristal roto"))
}
