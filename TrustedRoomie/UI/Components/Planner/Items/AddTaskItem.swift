//
//  AddTaskItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

public struct AddTaskItem: View {
    public var occupants: [HouseOccupant]
    public var isSaving: Bool
    /// Recibe el título y el id de la persona asignada; devuelve si se guardó.
    public var onAdd: (String, String) async -> Bool

    @State private var title = ""
    @State private var assigneeId: String?

    public init(occupants: [HouseOccupant], isSaving: Bool = false, onAdd: @escaping (String, String) async -> Bool) {
        self.occupants = occupants
        self.isSaving = isSaving
        self.onAdd = onAdd
    }

    public var body: some View {
        BaseCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Input(placeHolder: "planner.tasks.new", text: $title)

                HStack {
                    Text("planner.tasks.assign_to")
                        .font(.dmSans(.semiBold, size: 12))
                        .foregroundStyle(Color.roomie.mute)
                        .accessibilityHidden(true)
                    Picker("planner.tasks.assign_to", selection: $assigneeId) {
                        Text("common.select_option").tag(String?.none)
                        ForEach(occupants) { occupant in
                            Text(verbatim: occupant.displayName).tag(String?.some(occupant.userId))
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .tint(Color.roomie.pine)
                }

                GreenCTAButton(text: "planner.tasks.add", systemIcon: "plus", color: Color.roomie.pine) {
                    guard let assigneeId else { return }
                    Task {
                        if await onAdd(title, assigneeId) {
                            title = ""
                            self.assigneeId = nil
                        }
                    }
                }
                .formSubmitState(
                    isEnabled: AgendaViewModel.validTitle(title) != nil && assigneeId != nil && !isSaving,
                    isSubmitting: isSaving
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    AddTaskItem(occupants: [HouseOccupant(id: "1", userId: "1", user: OccupantUser(name: "Mariana"))]) { _, _ in true }
        .padding()
}
