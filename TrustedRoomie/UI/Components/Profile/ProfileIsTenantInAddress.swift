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
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.string("profile.housing.title").uppercased())
                .roomieFont(.section)
                .foregroundStyle(Color.roomie.mute)

            SwitchItem(
                title: L10n.string("profile.housing.lives_here"),
                systemIcon: "house",
                isOn: Binding(get: { isLivingHere }, set: onChange)
            )
            .disabled(isSaving)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }
}

#Preview {
    ProfileIsLeaseHolderInAddress(isLivingHere: true) { _ in }
        .padding()
        .bg()
}
