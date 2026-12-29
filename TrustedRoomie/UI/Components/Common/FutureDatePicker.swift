//
//  FutureDatePicker.swift
//  TrustedRoomie
//

import SwiftUI

/// Selector de fecha de los formularios, desde hoy.
struct FutureDatePicker: View {
    let label: LocalizedStringKey
    @Binding var date: Date

    var body: some View {
        DatePicker(
            label,
            selection: $date,
            in: Calendar.current.startOfDay(for: .now)...,
            displayedComponents: .date
        )
        .roomieFont(.captionStrong)
        .foregroundStyle(Color.roomie.mute)
        .tint(Color.roomie.pine)
    }
}
