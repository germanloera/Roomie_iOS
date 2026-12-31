//
//  PublishAddText.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Campo de texto individual con botón para eliminar (icono de basura) alojado en `BaseCard`.
/// Equivalente en SwiftUI al composable `PublishAddText` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishAddText: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var text: String
    public var placeHolder: String
    public var onTextChanged: ((String) -> Void)?
    public var onTap: (() -> Void)?

    @Binding private var textBinding: String
    @State private var internalText: String = ""
    private let isExternalBinding: Bool

    /// Inicializador con Binding directo (SwiftUI).
    public init(
        text: Binding<String>,
        placeHolder: String = "",
        onTextChanged: ((String) -> Void)? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self.text = text.wrappedValue
        self.placeHolder = placeHolder
        self._textBinding = text
        self.isExternalBinding = true
        self.onTextChanged = onTextChanged
        self.onTap = onTap
    }

    /// Inicializador con valor por defecto (Compose).
    public init(
        text: String = "",
        placeHolder: String = "",
        onTextChanged: ((String) -> Void)? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self.text = text
        self.placeHolder = placeHolder
        self._textBinding = .constant("")
        self.isExternalBinding = false
        self._internalText = State(initialValue: text)
        self.onTextChanged = onTextChanged
        self.onTap = onTap
    }

    private var currentBinding: Binding<String> {
        if isExternalBinding {
            return Binding(
                get: { textBinding },
                set: { newValue in
                    textBinding = newValue
                    onTextChanged?(newValue)
                }
            )
        } else {
            return Binding(
                get: { internalText },
                set: { newValue in
                    internalText = newValue
                    onTextChanged?(newValue)
                }
            )
        }
    }

    public var body: some View {
        HStack(spacing: 0) {
            Input(
                placeHolder: placeHolder,
                text: currentBinding
            )
            .frame(maxWidth: .infinity)

            PublishRemoveButton(item: currentBinding.wrappedValue, action: onTap)
        }
    }
}

private struct PublishRemoveButton: View {
    let item: String
    var action: (() -> Void)?

    var body: some View {
        Button {
            action?()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.roomie.mute)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(L10n.string("common.delete")) \(item)"))
    }
}

public struct PublishAddMultipleText: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State public var service: ListingSharedService
    
    public var onTextChanged: ((ListingSharedService) -> Void)?
    public var onAmountChanged: ((ListingSharedService) -> Void)?
    public var onTap: (() -> Void)?

    @State private var internalText: String
    @State private var internalAmount: String
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(
        service: ListingSharedService,
        onTextChanged: ((ListingSharedService) -> Void)? = nil,
        onAmountChanged: ((ListingSharedService) -> Void)? = nil,
        onTap: (() -> Void)? = nil
    ) {
        self._service = State(initialValue: service)
        self._internalText = State(initialValue: service.name)
        self._internalAmount = State(initialValue: service.amount.inputText)
        self.onTextChanged = onTextChanged
        self.onAmountChanged = onAmountChanged
        self.onTap = onTap
    }

    public var body: some View {
        // Con letra de accesibilidad el concepto y el monto no caben en una línea.
        let isStacked = typeSize.isAccessibilitySize
        let fields = isStacked ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))

        HStack(spacing: 8) {
            fields {
                Input(
                    placeHolder: "listing.publish.concept_placeholder",
                    text: $internalText,
                    onTextChanged: { newValue in
                        service.name = newValue
                        onTextChanged?(service)
                    }
                )
                .frame(maxWidth: .infinity)

                Input(
                    placeHolder: "0.00",
                    text: $internalAmount,
                    format: .currency(),
                    onTextChanged: { newValue in
                        service.amount = Double(newValue) ?? 0.0
                        onTextChanged?(service)
                    }
                )
                .frame(maxWidth: isStacked ? .infinity : 120)
                .environment(\.inputLabel, "\(L10n.string("bottomsheet.shared_payment.amount_label")) \(internalText)")
            }

            PublishRemoveButton(item: internalText, action: onTap)
                .padding(.leading, -8)
        }
    }
}

