//
//  PlannerEventTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

struct PlannerEventTab: View {
    let vm: AgendaViewModel

    var body: some View {
        AddEventItem(isSaving: vm.isSaving, onAdd: vm.addEvent)

        if vm.house.events.isEmpty {
            Text("planner.events.empty")
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.mute)
        }
        ForEach(vm.house.events) { item($0) }

        if !vm.house.completedEvents.isEmpty {
            RoomieSectionHeader(text: "planner.events.completed")
            ForEach(vm.house.completedEvents) { item($0, readOnly: true) }
        }
    }

    private func item(_ event: Event, readOnly: Bool = false) -> some View {
        EventItem(
            dateText: event.eventDate.shortSQLDate,
            title: event.title,
            time: event.eventTime.shortTime,
            readOnly: readOnly
        ) {
            Task { await vm.delete(event) }
        }
    }
}
