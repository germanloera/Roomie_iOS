//
//  PlannerEventTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

struct PlannerEventTab: View {
    let house: AgendaViewModel.House
    let onDelete: (Event) -> Void

    var body: some View {
        DashboardGrid {
            if let next = house.events.first {
                HeroCard(
                    label: L10n.string("planner.hero.next_event"),
                    value: next.eventDate.shortSQLDate,
                    valueDetail: next.eventTime.shortTime,
                    message: next.title
                )
            }
        } blocks: {
            DashboardSection(
                title: L10n.string("home.section.upcoming_events"),
                emptyText: house.events.isEmpty ? L10n.string("planner.events.empty") : nil
            ) {
                ForEach(house.events, content: item)
            }

            if !house.completedEvents.isEmpty {
                DashboardSection(title: L10n.string("planner.events.completed")) {
                    ForEach(house.completedEvents, content: item)
                }
            }
        }
    }

    private func item(_ event: Event) -> some View {
        EventItem(date: event.eventDate, title: event.title, time: event.eventTime.shortTime) { onDelete(event) }
    }
}
