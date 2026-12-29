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
        ProfileSection(title: L10n.string("profile.housing.title")) {
            ProfileCard {
                HStack(spacing: 12) {
                    ProfileRow(
                        icon: Image(systemName: "house"),
                        title: L10n.string("profile.housing.lives_here")
                    )
                    .accessibilityHidden(true)

                    Toggle("profile.housing.lives_here", isOn: Binding(get: { isLivingHere }, set: onChange))
                        .labelsHidden()
                        .tint(Color.roomie.pine)
                        .disabled(isSaving)
                }
            }
        }
    }
}

#Preview {
    ProfileIsLeaseHolderInAddress(isLivingHere: true) { _ in }
        .padding()
        .bg()
}
