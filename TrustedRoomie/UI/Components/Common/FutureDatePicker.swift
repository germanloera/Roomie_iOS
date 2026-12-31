//
//  FutureDatePicker.swift
//  TrustedRoomie
//

import SwiftUI

/// Fecha de los formularios, desde hoy. Es nil hasta que el usuario la elige.
struct FutureDatePicker: View {
    let label: LocalizedStringKey
    @Binding var date: Date?

    var body: some View {
        let isPast = date.map { !$0.isTodayOrLater } ?? false
        VStack(alignment: .leading, spacing: 4) {
            PickerField(
                label: label,
                placeholder: "date_input.select_date",
                icon: "calendar",
                hasError: isPast,
                value: isPast ? nil : date?.sqlDay.longSQLDate,
                selection: $date
            ) { draft in
                DatePicker(label, selection: draft, in: Calendar.current.startOfDay(for: .now)..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            FormErrorText(message: isPast ? L10n.string("date_input.error") : nil)
        }
    }
}

/// Hora de los formularios. Es nil hasta que el usuario la elige; su día no cuenta.
struct TimePicker: View {
    let label: LocalizedStringKey
    @Binding var time: Date?

    var body: some View {
        PickerField(
            label: label,
            placeholder: "date_input.select_time",
            icon: "clock",
            value: time?.formatted(date: .omitted, time: .shortened),
            selection: $time
        ) { draft in
            DatePicker(label, selection: draft, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
        }
    }
}

/// Etiqueta y valor. Al tocarlo abre `picker` en una hoja, que solo guarda con Aceptar.
private struct PickerField<Picker: View>: View {
    let label: LocalizedStringKey
    let placeholder: LocalizedStringKey
    let icon: String
    var hasError = false
    let value: String?
    @Binding var selection: Date?
    @ViewBuilder let picker: (Binding<Date>) -> Picker

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var draft = Date.now
    @State private var isOpen = false

    private var valueText: Text { value.map { Text(verbatim: $0) } ?? Text(placeholder) }

    var body: some View {
        // Con letra de accesibilidad la etiqueta no cabe al lado de la fecha y se recorta.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))

        Button {
            // Una fecha que ya pasó queda fuera del calendario.
            draft = value == nil ? .now : selection ?? .now
            isOpen = true
        } label: {
            layout {
                Text(label)
                    .roomieFont(.captionStrong)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 8) {
                    valueText
                        .roomieFont(.body)
                        .foregroundStyle(value == nil ? Color.roomie.mute : Color.roomie.ink)
                    Image(systemName: icon)
                        .foregroundStyle(Color.roomie.mute)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background(Color.roomie.inputBackground, in: RoomieShapes.medium)
                .overlay {
                    RoomieShapes.medium.strokeBorder(hasError ? Color.roomie.error : Color.roomie.line, lineWidth: 1)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(BaseSimpleButtonStyle())
        .accessibilityLabel(label)
        .accessibilityValue(valueText)
        .roomieSheet(isPresented: $isOpen, detents: [.medium, .large]) {
            NavigationStack {
                ScrollView {
                    picker($draft)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 16)
                }
                .scrollBounceBehavior(.basedOnSize)
                .navigationTitle(placeholder)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("common.cancel") { isOpen = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("common.accept") {
                            selection = draft
                            isOpen = false
                        }
                    }
                }
            }
            .tint(Color.roomie.pine)
        }
    }
}
