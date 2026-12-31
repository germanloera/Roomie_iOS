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
    public var onAdd: (_ title: String, _ date: Date, _ time: Date) async -> Bool

    @State private var title = ""
    @State private var date: Date?
    @State private var time: Date?

    public init(isSaving: Bool = false, onAdd: @escaping (String, Date, Date) async -> Bool) {
        self.isSaving = isSaving
        self.onAdd = onAdd
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Input(placeHolder: "planner.events.new", text: $title)

            FutureDatePicker(label: "planner.field.date", date: $date)

            TimePicker(label: "planner.field.time", time: $time)

            GreenCTAButton(text: "planner.events.add", systemIcon: "plus", color: Color.roomie.pineFill) {
                guard let date, let time else { return }
                Task {
                    if await onAdd(title, date, time) {
                        title = ""
                        self.date = nil
                        self.time = nil
                    }
                }
            }
            .formSubmitState(isEnabled: canAdd && !isSaving, isSubmitting: isSaving)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var canAdd: Bool {
        AgendaViewModel.validTitle(title) != nil && date?.isTodayOrLater == true && time != nil
    }
}

#Preview {
    AddEventItem { _, _, _ in true }
        .padding()
}
