//
//  RoomieSectionHeader.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Encabezado de sección de una lista.
/// Equivalente en SwiftUI al composable `RoomieSectionHeader` de Jetpack Compose (`ui.components.roomies`).
public struct RoomieSectionHeader: View {
    public var text: LocalizedText

    public init(text: LocalizedText = "") {
        self.text = text
    }

    public init(text: String) {
        self.init(text: LocalizedText(text))
    }

    public var body: some View {
        text.text
            .roomieFont(.bodyStrong)
            .foregroundStyle(Color.roomie.ink)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 20)
    }
}

#Preview {
    RoomieSectionHeader(text: "Solicitudes de salida (1)")
        .padding()
        .bg()
}
