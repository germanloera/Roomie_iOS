//
//  BaseListingCardSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Sección base para tarjetas de listing sin tarjeta: divisor, título, elemento derecho opcional y contenido.
/// Equivalente en SwiftUI al composable `BaseListingCardSection` de Jetpack Compose (`ui.base`).
public struct BaseListingCardSection<Content: View>: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(\.dynamicTypeSize) private var typeSize

    public var label: LocalizedText
    public var rightItem: AnyView?
    public var content: Content?

    public init<R: View>(
        label: LocalizedText = "",
        @ViewBuilder rightItem: () -> R,
        @ViewBuilder content: () -> Content
    ) {
        self.label = label
        self.rightItem = AnyView(rightItem())
        self.content = content()
    }

    public init(
        label: LocalizedText = "",
        @ViewBuilder content: () -> Content
    ) {
        self.label = label
        self.rightItem = nil
        self.content = content()
    }

    
    public init<R: View>(
        label: String,
        @ViewBuilder rightItem: () -> R,
        @ViewBuilder content: () -> Content
    ) {
        self.init(label: LocalizedText(label), rightItem: rightItem, content: content)
    }

    public init(
        label: String,
        @ViewBuilder content: () -> Content
    ) {
        self.init(label: LocalizedText(label), content: content)
    }

    public var body: some View {
        // Con letra de accesibilidad, uno al lado del otro parte las palabras del título.
        let header = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout())

        VStack(alignment: .leading, spacing: 12) {
            Rectangle().fill(Color.roomie.line).frame(height: 1)

            header {
                if !label.isEmpty {
                    label.text
                        .roomieFont(.heading)
                        .foregroundStyle(Color.roomie.ink)
                        .accessibilityAddTraits(.isHeader)
                }

                Spacer(minLength: 0)

                if let rightItem {
                    rightItem
                }
            }

            if let content {
                content
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
    }
}

public extension BaseListingCardSection where Content == EmptyView {
    init(label: LocalizedText = "") {
        self.label = label
        self.rightItem = nil
        self.content = nil
    }

    init(label: String) {
        self.label = LocalizedText(label)
        self.rightItem = nil
        self.content = nil
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            BaseListingCardSection(label: "Información") {
                Text("Contenido de prueba de la sección dentro de la tarjeta.")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.ink)
            }

            BaseListingCardSection(
                label: "Reglas",
                rightItem: {
                    Text("Editar")
                        .roomieFont(.captionStrong)
                        .foregroundStyle(Color.roomie.pine)
                }
            ) {
                Text("No fumar en áreas comunes.")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.ink)
            }
        }
        .padding()
    }
}
