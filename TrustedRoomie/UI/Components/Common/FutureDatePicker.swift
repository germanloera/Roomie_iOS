//
//  FutureDatePicker.swift
//  TrustedRoomie
//

import SwiftUI

/// Selector de fecha de los formularios, desde hoy.
struct FutureDatePicker: View {
    let label: LocalizedStringKey
    @Binding var date: Date

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            // Con letra de accesibilidad la etiqueta no cabe al lado de la fecha y se recorta.
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    Text(label).accessibilityHidden(true)
                    picker.labelsHidden()
                }
            } else {
                picker
            }
        }
        .roomieFont(.captionStrong)
        .foregroundStyle(Color.roomie.mute)
        .tint(Color.roomie.pine)
    }

    private var picker: some View {
        DatePicker(
            label,
            selection: $date,
            in: Calendar.current.startOfDay(for: .now)...,
            displayedComponents: .date
        )
    }
}
