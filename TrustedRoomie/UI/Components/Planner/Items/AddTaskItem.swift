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

    private var assigneeLabel: Text {
        if let assignee = occupants.first(where: { $0.userId == assigneeId }) {
            return Text(verbatim: assignee.displayName)
        } else {
            return Text("common.select_option")
        }
    }

    public var body: some View {
        BaseCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Input(placeHolder: "planner.tasks.new", text: $title)

                HStack {
                    Text("planner.tasks.assign_to")
                        .roomieFont(.captionStrong)
                        .foregroundStyle(Color.roomie.mute)
                        .accessibilityHidden(true)
                    // Menu y no Picker suelto: el Picker no crece en alto con texto grande.
                    Menu {
                        Picker("planner.tasks.assign_to", selection: $assigneeId) {
                            Text("common.select_option").tag(String?.none)
                            ForEach(occupants) { occupant in
                                Text(verbatim: occupant.displayName).tag(String?.some(occupant.userId))
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            assigneeLabel.roomieFont(.body)
                            Image(systemName: "chevron.up.chevron.down").font(.footnote)
                        }
                        .foregroundStyle(Color.roomie.pine)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel(Text("planner.tasks.assign_to"))
                    .accessibilityValue(assigneeLabel)
                }

                GreenCTAButton(text: "planner.tasks.add", systemIcon: "plus", color: Color.roomie.pineFill) {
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
