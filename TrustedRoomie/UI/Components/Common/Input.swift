//
//  Input.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI
import UIKit

extension EnvironmentValues {
    /// Etiqueta del campo para VoiceOver; la pone `InputWithLabel`.
    @Entry var inputLabel: String?
}

/// Componente de campo de texto personalizado con soporte para contraseñas, validación, restricciones y formateo en vivo.
public struct Input: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(\.inputLabel) private var inputLabel: String?
    @FocusState private var isFieldFocused: Bool

    public var placeHolder: LocalizedText
    public var lines: Int
    public var isSecure: Bool
    public var format: InputFormat
    public var restrictions: [InputRestriction]
    public var forceShowError: Bool
    public var onTextChanged: ((String) -> Void)?
    public var onValidationChanged: ((_ isValid: Bool, _ failedRestrictions: [InputRestriction]) -> Void)?

    @Binding private var textBinding: String
    @State private var internalText: String = ""
    private let isExternalBinding: Bool

    @State private var displayFormattedText: String = ""
    @State private var isPasswordRevealed: Bool = false
    @State private var hasInteracted: Bool = false
    @State private var failedRestrictions: [InputRestriction] = []

    // MARK: - Initializers

    /// Inicializador principal con Binding directo (patrón estándar en SwiftUI).
    public init(
        placeHolder: LocalizedText = "",
        text: Binding<String>,
        lines: Int = 1,
        isSecure: Bool = false,
        format: InputFormat = .none,
        restrictions: [InputRestriction] = [],
        forceShowError: Bool = false,
        onTextChanged: ((String) -> Void)? = nil,
        onValidationChanged: ((_ isValid: Bool, _ failedRestrictions: [InputRestriction]) -> Void)? = nil
    ) {
        self.placeHolder = placeHolder
        self.lines = lines
        self.isSecure = isSecure
        self.format = format
        self.restrictions = restrictions
        self.forceShowError = forceShowError
        self._textBinding = text
        self.isExternalBinding = true
        self.onTextChanged = onTextChanged
        self.onValidationChanged = onValidationChanged
    }

    /// Inicializador con valor por defecto y callback opcional.
    public init(
        placeHolder: LocalizedText = "",
        text: String = "",
        lines: Int = 1,
        isSecure: Bool = false,
        format: InputFormat = .none,
        restrictions: [InputRestriction] = [],
        forceShowError: Bool = false,
        onTextChanged: ((String) -> Void)? = nil,
        onValidationChanged: ((_ isValid: Bool, _ failedRestrictions: [InputRestriction]) -> Void)? = nil
    ) {
        self.placeHolder = placeHolder
        self.lines = lines
        self.isSecure = isSecure
        self.format = format
        self.restrictions = restrictions
        self.forceShowError = forceShowError
        self._textBinding = .constant("")
        self.isExternalBinding = false
        self._internalText = State(initialValue: text)
        self.onTextChanged = onTextChanged
        self.onValidationChanged = onValidationChanged
    }

    
    public init(
        placeHolder: String,
        text: Binding<String>,
        lines: Int = 1,
        isSecure: Bool = false,
        format: InputFormat = .none,
        restrictions: [InputRestriction] = [],
        forceShowError: Bool = false,
        onTextChanged: ((String) -> Void)? = nil,
        onValidationChanged: ((_ isValid: Bool, _ failedRestrictions: [InputRestriction]) -> Void)? = nil
    ) {
        self.init(
            placeHolder: LocalizedText(placeHolder),
            text: text,
            lines: lines,
            isSecure: isSecure,
            format: format,
            restrictions: restrictions,
            forceShowError: forceShowError,
            onTextChanged: onTextChanged,
            onValidationChanged: onValidationChanged
        )
    }

    public init(
        placeHolder: String,
        text: String = "",
        lines: Int = 1,
        isSecure: Bool = false,
        format: InputFormat = .none,
        restrictions: [InputRestriction] = [],
        forceShowError: Bool = false,
        onTextChanged: ((String) -> Void)? = nil,
        onValidationChanged: ((_ isValid: Bool, _ failedRestrictions: [InputRestriction]) -> Void)? = nil
    ) {
        self.init(
            placeHolder: LocalizedText(placeHolder),
            text: text,
            lines: lines,
            isSecure: isSecure,
            format: format,
            restrictions: restrictions,
            forceShowError: forceShowError,
            onTextChanged: onTextChanged,
            onValidationChanged: onValidationChanged
        )
    }

    // MARK: - Computed Properties

    private var currentRawText: String {
        get {
            isExternalBinding ? textBinding : internalText
        }
    }

    private var shouldShowError: Bool {
        guard !failedRestrictions.isEmpty else { return false }
        if forceShowError { return true }
        if hasInteracted { return true }
        return !currentRawText.isEmpty
    }

    /// Etiqueta (o el ejemplo, si no hay) y el error visible.
    private var spokenLabel: Text {
        let label = inputLabel.map { Text(verbatim: $0) } ?? placeHolder.text
        guard shouldShowError, let error = failedRestrictions.first else { return label }
        return Text(verbatim: [inputLabel, error.errorMessage].compactMap { $0 }.joined(separator: ", "))
    }

    // MARK: - Body

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ZStack(alignment: .topLeading) {
                    if displayFormattedText.isEmpty {
                        placeHolder.text
                            // Un correo de ejemplo se interpreta como enlace y saldría en azul.
                            .tint(Color.roomie.mute)
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                            .padding(.top, lines > 1 ? 2 : 0)
                            // Lo lee el campo.
                            .accessibilityHidden(true)
                    }

                    Group {
                        if isSecure && !isPasswordRevealed {
                            SecureField("", text: formattedTextBinding)
                                .focused($isFieldFocused)
                                .textFieldStyle(.plain)
                                .roomieFont(.body)
                                .foregroundStyle(Color.roomie.ink)
                        } else if lines > 1 {
                            TextEditor(text: formattedTextBinding)
                                .focused($isFieldFocused)
                                .roomieFont(.body)
                                .foregroundStyle(Color.roomie.ink)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: CGFloat(lines * 22))
                        } else {
                            TextField("", text: formattedTextBinding)
                                .keyboardType(format.keyboardType)
                                .focused($isFieldFocused)
                                .textFieldStyle(.plain)
                                .roomieFont(.body)
                                .foregroundStyle(Color.roomie.ink)
                        }
                    }
                    .accessibilityLabel(spokenLabel)
                    .accessibilityHint(displayFormattedText.isEmpty && inputLabel != nil ? placeHolder.text : Text(verbatim: ""))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if isSecure {
                    Button {
                        isPasswordRevealed.toggle()
                    } label: {
                        Image(systemName: isPasswordRevealed ? "eye.slash.fill" : "eye.fill")
                            .foregroundStyle(Color.roomie.mute)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, lines > 1 ? 12 : 14)
            .background(Color.roomie.inputBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(shouldShowError ? Color.roomie.error : Color.roomie.inputBorder, lineWidth: shouldShowError ? 1.5 : 1)
            )

            if shouldShowError, let firstError = failedRestrictions.first {
                Text(firstError.errorMessage)
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.error)
                    .padding(.horizontal, 4)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: shouldShowError)
        .onAppear {
            initializeContent()
        }
        .onChange(of: isExternalBinding ? textBinding : internalText) { _, newRaw in
            handleExternalRawChange(newRaw)
        }
        .onChange(of: displayFormattedText) {
            displayFormattedText = format.format(rawText: currentRawText)
        }
        .onChange(of: isFieldFocused) { _, isFocused in
            if !isFocused {
                hasInteracted = true
            }
        }
    }

    // MARK: - Text Binding Adapter

    private var formattedTextBinding: Binding<String> {
        Binding(
            get: { displayFormattedText },
            set: { newDisplay in
                hasInteracted = true
                let sanitizedRaw = format.sanitizeToRaw(newDisplay)
                let properlyFormatted = format.format(rawText: sanitizedRaw)

                // Si no se aceptó nada, el estado no cambiaría y el campo seguiría mostrando lo descartado
                // ("100" en vez de "10"): se guarda tal cual y `onChange` lo corrige.
                displayFormattedText = sanitizedRaw == currentRawText ? newDisplay : properlyFormatted
                updateRawText(sanitizedRaw)
                runValidation(for: sanitizedRaw)
            }
        )
    }

    // MARK: - Validation & State Updates

    private func initializeContent() {
        let raw = currentRawText
        displayFormattedText = format.format(rawText: raw)
        runValidation(for: raw)
    }

    private func handleExternalRawChange(_ newRaw: String) {
        let currentSanitizedDisplay = format.sanitizeToRaw(displayFormattedText)
        if currentSanitizedDisplay != newRaw {
            displayFormattedText = format.format(rawText: newRaw)
        }
        runValidation(for: newRaw)
    }

    private func updateRawText(_ newRaw: String) {
        if isExternalBinding {
            textBinding = newRaw
        } else {
            internalText = newRaw
        }
        onTextChanged?(newRaw)
    }

    private func runValidation(for raw: String) {
        let failed = restrictions.filter { !$0.validator(raw) }
        failedRestrictions = failed
        let isValid = failed.isEmpty
        onValidationChanged?(isValid, failed)
    }
}

// MARK: - InputWithIcon

/// Campo de entrada de texto con icono prefijado (InputWithIcon).
public struct InputWithIcon: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var placeHolder: LocalizedText
    public var lines: Int
    public var icon: Image
    public var onTextChanged: ((String) -> Void)?
    private var showsClearButton = false

    @Binding private var textBinding: String
    @State private var internalText: String = ""
    private let isExternalBinding: Bool

    public init(
        placeHolder: LocalizedText = "",
        text: Binding<String>,
        lines: Int = 1,
        icon: Image = Image("outline_search_24"),
        showsClearButton: Bool = false,
        onTextChanged: ((String) -> Void)? = nil
    ) {
        self.placeHolder = placeHolder
        self.lines = lines
        self.icon = icon
        self.showsClearButton = showsClearButton
        self._textBinding = text
        self.isExternalBinding = true
        self.onTextChanged = onTextChanged
    }

    public init(
        placeHolder: LocalizedText = "",
        text: String = "",
        lines: Int = 1,
        icon: Image = Image("outline_search_24"),
        onTextChanged: ((String) -> Void)? = nil
    ) {
        self.placeHolder = placeHolder
        self.lines = lines
        self.icon = icon
        self._textBinding = .constant("")
        self.isExternalBinding = false
        self._internalText = State(initialValue: text)
        self.onTextChanged = onTextChanged
    }

    public init(
        placeHolder: LocalizedText = "",
        text: String = "",
        lines: Int = 1,
        iconName: String,
        onTextChanged: ((String) -> Void)? = nil
    ) {
        self.placeHolder = placeHolder
        self.lines = lines
        self.icon = Image(iconName)
        self._textBinding = .constant("")
        self.isExternalBinding = false
        self._internalText = State(initialValue: text)
        self.onTextChanged = onTextChanged
    }

    
    public init(
        placeHolder: String,
        text: Binding<String>,
        lines: Int = 1,
        icon: Image = Image("outline_search_24"),
        showsClearButton: Bool = false,
        onTextChanged: ((String) -> Void)? = nil
    ) {
        self.init(
            placeHolder: LocalizedText(placeHolder),
            text: text,
            lines: lines,
            icon: icon,
            showsClearButton: showsClearButton,
            onTextChanged: onTextChanged
        )
    }

    public init(
        placeHolder: String,
        text: String = "",
        lines: Int = 1,
        icon: Image = Image("outline_search_24"),
        onTextChanged: ((String) -> Void)? = nil
    ) {
        self.init(
            placeHolder: LocalizedText(placeHolder),
            text: text,
            lines: lines,
            icon: icon,
            onTextChanged: onTextChanged
        )
    }

    public init(
        placeHolder: String,
        text: String = "",
        lines: Int = 1,
        iconName: String,
        onTextChanged: ((String) -> Void)? = nil
    ) {
        self.init(
            placeHolder: LocalizedText(placeHolder),
            text: text,
            lines: lines,
            iconName: iconName,
            onTextChanged: onTextChanged
        )
    }

    private var currentTextBinding: Binding<String> {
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
        HStack(spacing: 10) {
            icon
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
                .padding(1)
                .foregroundStyle(Color.roomie.mute)

            ZStack(alignment: .leading) {
                if currentTextBinding.wrappedValue.isEmpty {
                    placeHolder.text
                        // Un correo de ejemplo se interpreta como enlace y saldría en azul.
                        .tint(Color.roomie.mute)
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                }

                TextField("", text: currentTextBinding)
                    .textFieldStyle(.plain)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.ink)
            }

            if showsClearButton, !currentTextBinding.wrappedValue.isEmpty {
                Button {
                    currentTextBinding.wrappedValue = ""
                } label: {
                    Image(systemName: "xmark")
                        .foregroundStyle(Color.roomie.mute)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("common.clear_search")
                // La zona táctil ocupa el margen del campo, sin hacerlo más alto.
                .padding(.vertical, -12)
                .padding(.trailing, -14)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.roomie.inputBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.roomie.inputBorder, lineWidth: 1)
        )
    }
}

// MARK: - Previews

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        ScrollView {
            VStack(spacing: 20) {
                Input(
                    placeHolder: "Ingresa tu nombre",
                    restrictions: [.notEmpty()]
                )

                Input(
                    placeHolder: "Contraseña segura",
                    isSecure: true,
                    restrictions: [
                        .minLength(min: 8),
                        .hasUppercase(),
                        .hasDigit(),
                        .hasSpecialChar()
                    ]
                )

                Input(
                    placeHolder: "Teléfono",
                    format: .phone(),
                    restrictions: [
                        .minLength(min: 10, message: "Debe incluir los 10 dígitos")
                    ]
                )

                Input(
                    placeHolder: "Precio o Renta mensual",
                    format: .currency(symbol: "$"),
                    restrictions: [.notEmpty()]
                )

                InputWithIcon(
                    placeHolder: "Buscar habitaciones o zonas...",
                    iconName: "outline_search_24"
                )
            }
            .padding()
        }
    }
}
