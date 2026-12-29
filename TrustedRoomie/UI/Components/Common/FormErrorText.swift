//
//  FormErrorText.swift
//  TrustedRoomie
//

import SwiftUI

/// Error de un formulario. No ocupa espacio si no hay ninguno.
struct FormErrorText: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.error)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onAppear { AccessibilityNotification.Announcement(message).post() }
        }
    }
}
