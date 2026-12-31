//
//  RequiredInput.swift
//  TrustedRoomie
//

import SwiftUI

/// Campo obligatorio de un anuncio: asterisco en la etiqueta y error si falta llenarlo.
struct RequiredInput: View {
    let label: String
    let placeHolder: LocalizedText
    @Binding var text: String
    var format: InputFormat = .none
    let showsError: Bool
    var isValid: @Sendable (String) -> Bool = InputRestriction.notEmpty().validator

    var body: some View {
        let name = L10n.string(label)
        var input = InputWithLabel(
            label: LocalizedText(verbatim: "\(name) *"),
            placeHolder: placeHolder,
            text: $text,
            format: format,
            restrictions: [.custom(message: L10n.Validation.notEmpty(), validator: isValid)],
            forceShowError: showsError
        )
        input.spokenLabel = String(localized: "listing.publish.required_field \(name)")
        return input
    }
}
