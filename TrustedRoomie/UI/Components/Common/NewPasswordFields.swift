//
//  NewPasswordFields.swift
//  TrustedRoomie
//

import SwiftUI

/// Contraseña nueva y su confirmación, con las mismas reglas al cambiarla y al recuperarla.
struct NewPasswordFields: View {
    @Binding var newPassword: String
    @Binding var confirmation: String

    private static let rules: [InputRestriction] = [.minLength(min: 8), .hasUppercase(), .hasDigit(), .hasSpecialChar()]

    static func isValid(_ newPassword: String, confirmation: String) -> Bool {
        newPassword == confirmation && rules.allSatisfy { $0.validator(newPassword) }
    }

    var body: some View {
        InputWithLabel(
            label: "settings.change_password.new_pwd",
            placeHolder: "auth.signin.password_placeholder",
            text: $newPassword,
            isSecure: true,
            restrictions: Self.rules
        )

        InputWithLabel(
            label: "settings.change_password.confirm_pwd",
            placeHolder: "",
            text: $confirmation,
            isSecure: true,
            restrictions: [
                .custom(id: "PASSWORD_MATCH", message: L10n.Validation.passwordsDoNotMatch()) { [newPassword] in $0 == newPassword }
            ]
        )
    }
}
