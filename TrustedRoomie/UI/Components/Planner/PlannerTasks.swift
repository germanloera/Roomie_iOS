//
//  PlannerTasks.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

struct PlannerTasks: View {
    let vm: AgendaViewModel
    let onDelete: (HouseTask) -> Void

    var body: some View {
        let tasks = vm.pendingTasks
        let open = tasks.filter { !$0.done }

        DashboardGrid {
            HeroCard(
                label: L10n.string("planner.hero.own_tasks"),
                value: open.count(where: vm.isOwn).formatted(),
                valueDetail: L10n.Planner.ofHouse(open.count)
            )
        } blocks: {
            DashboardSection(
                title: L10n.string("home.tasks.title"),
                emptyText: tasks.isEmpty ? L10n.string("home.tasks.none_pending") : nil
            ) {
                ForEach(tasks, content: item)
            }

            if !vm.house.completedTasks.isEmpty {
                DashboardSection(title: L10n.string("planner.tasks.completed")) {
                    ForEach(vm.house.completedTasks, content: item)
                }
            }
        }
    }

    private func item(_ task: HouseTask) -> some View {
        TaskItem(
            title: task.title,
            time: vm.isOwn(task) ? L10n.string("home.tasks.assigned_to_you") : task.users?.displayName ?? "",
            isChecked: task.done,
            onTap: { onDelete(task) },
            onChange: { done in Task { await vm.setDone(task, done) } }
        )
    }
}
