//
//  ProfileIsTenantInAddress.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Interruptor con el que el titular indica si vive en su propiedad.
struct ProfileIsLeaseHolderInAddress: View {
    var isLivingHere: Bool
    var isSaving = false
    var onChange: (Bool) -> Void

    var body: some View {
        DashboardSection(title: L10n.string("profile.housing.title")) {
            FlatRow(
                title: L10n.string("profile.housing.lives_here"),
                leading: { IconCircle(systemName: "house") },
                // Sin margen, la lista recorta el borde del interruptor.
                detail: { toggle.labelsHidden().padding(.trailing, 2) }
            )
            // Un solo control: si no, VoiceOver lee el título dos veces.
            .accessibilityRepresentation { toggle }
        }
    }

    private var toggle: some View {
        Toggle("profile.housing.lives_here", isOn: Binding(get: { isLivingHere }, set: onChange))
            .tint(Color.roomie.pine)
            .disabled(isSaving)
    }
}

#Preview {
    ProfileIsLeaseHolderInAddress(isLivingHere: true) { _ in }
        .padding()
        .bg()
}
