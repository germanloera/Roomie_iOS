//
//  AddEventItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

public struct AddEventItem: View {
    public var isSaving: Bool
    /// Devuelve si se guardó.
    public var onAdd: (String, Date) async -> Bool

    @State private var title = ""
    @State private var date = Date.now

    public init(isSaving: Bool = false, onAdd: @escaping (String, Date) async -> Bool) {
        self.isSaving = isSaving
        self.onAdd = onAdd
    }

    public var body: some View {
        BaseCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Input(placeHolder: "planner.events.new", text: $title)

                FutureDatePicker(label: "planner.field.date", date: $date)

                DatePicker("planner.field.time", selection: $date, displayedComponents: .hourAndMinute)
                    .font(.dmSans(.semiBold, size: 12))
                    .foregroundStyle(Color.roomie.mute)
                    .tint(Color.roomie.pine)

                GreenCTAButton(text: "planner.events.add", systemIcon: "plus", color: Color.roomie.pine) {
                    Task {
                        if await onAdd(title, date) {
                            title = ""
                            date = .now
                        }
                    }
                }
                .formSubmitState(isEnabled: AgendaViewModel.validTitle(title) != nil && !isSaving, isSubmitting: isSaving)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    AddEventItem { _, _ in true }
        .padding()
}
