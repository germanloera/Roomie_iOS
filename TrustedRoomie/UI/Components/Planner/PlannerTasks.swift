//
//  PlannerTasks.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

struct PlannerTasks: View {
    let vm: AgendaViewModel

    var body: some View {
        AddTaskItem(occupants: vm.house.occupants, isSaving: vm.isSaving, onAdd: vm.addTask)

        if vm.house.tasks.isEmpty {
            Text("planner.tasks.empty")
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.mute)
        }
        ForEach(vm.house.tasks, content: item)

        if !vm.house.completedTasks.isEmpty {
            RoomieSectionHeader(text: "planner.tasks.completed")
            ForEach(vm.house.completedTasks, content: item)
        }
    }

    private func item(_ task: HouseTask) -> some View {
        TaskItem(
            title: task.title,
            time: task.users?.displayName ?? "",
            isChecked: task.done,
            onTap: { Task { await vm.delete(task) } },
            onChange: { done in Task { await vm.setDone(task, done) } }
        )
    }
}
