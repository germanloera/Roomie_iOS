import SwiftUI

/// Los bloques de Inicio: traducen el estado a los componentes de `Components/Dashboard`, que no saben de roles.
extension HomeDashboard {

    /// Máximo de filas en las listas que tienen "Ver todos".
    private static var maxRows: Int { 3 }

    // MARK: - Tarjeta principal

    @ViewBuilder
    var hero: some View {
        if state.isTitular { titularHero } else { tenantHero }
    }

    private var tenantHero: some View {
        HeroCard(
            label: L10n.string("home.summary.pending"),
            value: money(state.pending),
            message: tenantMessage,
            actionText: L10n.string(state.hasSomethingToPay ? "home.summary.pay" : "home.summary.view_payments"),
            action: onShowPayments
        )
    }

    private var tenantMessage: String {
        if let next = state.nextPayment {
            let date = next.dueDate.shortSQLDate
            return state.overduePayments.contains(next)
                ? L10n.Home.paymentWasDue(next.name, date)
                : L10n.Home.nextPayment(next.name, date)
        }
        return L10n.string(state.pending > 0 ? "home.hero.awaiting_host" : "home.hero.caught_up")
    }

    private var titularHero: some View {
        let total = state.paid + state.pending
        let progress = total > 0 ? Double(state.percent) / 100 : nil
        return HeroCard(
            label: L10n.string("home.overview.collected_this_month"),
            value: money(state.paid),
            valueDetail: total > 0 ? L10n.Payments.ofTotal(money(total)) : nil,
            progress: progress,
            progressText: progress?.formatted(.percent.precision(.fractionLength(0))),
            message: state.toConfirm > 0 ? L10n.Home.pendingConfirmations(state.toConfirm) : nil,
            actionText: L10n.string(state.toConfirm > 0 ? "payments.review" : "home.summary.view_payments"),
            action: onShowPayments
        )
    }

    // MARK: - Avisos

    @ViewBuilder
    var overdueAlert: some View {
        let overdue = state.overduePayments
        if !overdue.isEmpty {
            AttentionCard(
                title: L10n.Home.overduePayments(overdue.count),
                detail: overdue.map(\.name).joined(separator: ", "),
                systemIcon: "creditcard",
                tone: .urgent,
                action: onShowPayments
            )
        }
    }

    @ViewBuilder
    var incidentsAlert: some View {
        let incidents = state.openIncidents
        if let latest = incidents.first {
            AttentionCard(
                title: L10n.Home.openIncidents(incidents.count),
                detail: latest.title,
                systemIcon: "checkmark.shield",
                action: onShowIncidents
            )
        }
    }

    // MARK: - Solo titular

    var balancesSection: some View {
        let balances = state.roomieBalances
        return DashboardSection(
            title: L10n.string("home.balances.title"),
            emptyText: balances.isEmpty ? L10n.string("home.balances.empty") : nil
        ) {
            ForEach(balances) { balance in
                let name = balance.roomie.displayName
                FlatRow(
                    title: name,
                    subtitle: balance.owed > 0
                        ? L10n.Home.owes(money(balance.owed))
                        : L10n.string("home.balances.nothing_owed"),
                    showsChevron: false,
                    action: onShowPayments
                ) {
                    InitialsAvatar(initials: name.initials(), size: 40)
                } detail: {
                    chip(balance.status)
                }
            }
        }
    }

    @ViewBuilder
    private func chip(_ status: BalanceStatus) -> some View {
        switch status {
        case .overdue:
            Chip(
                text: "home.balances.overdue",
                color: Color.roomie.emergencyContainer,
                textColor: Color.roomie.emergencyText
            )
        case .inReview: YellowChip(text: "home.balances.to_validate")
        case .pending: Chip(text: "common.pending", color: Color.roomie.sand, textColor: Color.roomie.ink)
        case .upToDate: GreenChip(text: "home.balances.up_to_date")
        }
    }

    @ViewBuilder
    var invitationsSection: some View {
        let invitations = state.pendingInvitations
        if !invitations.isEmpty {
            DashboardSection(title: L10n.string("home.section.interested")) {
                ForEach(invitations) { invitation in
                    let name = invitation.users?.displayName ?? ""
                    RoomieListItem(
                        initial: name.initials(),
                        name: name,
                        sinceDate: L10n.Home.moveIn(invitation.proposedMoveInDate.shortSQLDate),
                        chipText: invitation.status.label
                    )
                }
            }
        }
    }

    // MARK: - Listas

    var paymentsSection: some View {
        let payments = state.pendingPayments.prefix(Self.maxRows)
        return DashboardSection(
            title: L10n.string("home.section.pending_payments"),
            actionText: L10n.string("common.view_all"),
            action: onShowPayments,
            emptyText: payments.isEmpty ? L10n.string("home.payments.none_pending") : nil
        ) {
            ForEach(payments) { payment in
                FlatRow(
                    title: payment.name,
                    subtitle: L10n.Home.paymentDue(payment.dueDate.shortSQLDate),
                    action: onShowPayments,
                    detail: {
                        Text(money(state.amountToShow(payment)))
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(Color.roomie.ink)
                    }
                )
            }
        }
    }

    var tasksSection: some View {
        let tasks = state.tasks.prefix(Self.maxRows)
        return DashboardSection(
            title: L10n.string("home.section.floor_tasks"),
            actionText: L10n.string("home.tasks.view_all"),
            action: onShowTasks,
            emptyText: tasks.isEmpty ? L10n.string("home.tasks.none_pending") : nil
        ) {
            ForEach(tasks) { task in
                TaskItem(
                    title: task.title,
                    time: state.isOwn(task.assignedToUserId)
                        ? L10n.string("home.tasks.assigned_to_you")
                        : task.users?.displayName ?? "",
                    isChecked: task.done,
                    onChange: { onTaskDone(task, $0) }
                )
            }
        }
    }

    var eventsSection: some View {
        let events = state.nextEvents.prefix(Self.maxRows)
        return DashboardSection(
            title: L10n.string("home.section.upcoming_events"),
            actionText: L10n.string("common.view_all"),
            action: onShowEvents,
            emptyText: events.isEmpty ? L10n.string("planner.events.empty") : nil
        ) {
            ForEach(events) { event in
                EventItem(date: event.eventDate, title: event.title, time: event.eventTime.shortTime, readOnly: true)
            }
        }
    }

    // MARK: - Tu casa

    var houseSection: some View {
        let names = state.occupants.map(\.displayName)
        return DashboardSection(title: L10n.string("home.house.title")) {
            if !names.isEmpty {
                FlatRow(
                    title: L10n.Roomies.membersCount(names.count),
                    subtitle: names.joined(separator: ", "),
                    action: onShowRoomies,
                    leading: { AvatarStack(names: names) }
                )
            }
            if let listing = state.listing, let id = listing.id {
                FlatRow(
                    title: listing.title,
                    subtitle: L10n.string("home.house.view_listing"),
                    action: { onShowListing(id) },
                    leading: { iconCircle("house") }
                )
            }
            if state.isTitular {
                FlatRow(
                    title: L10n.string("home.house.manage_listings"),
                    action: onManageListings,
                    leading: { iconCircle("list.bullet") }
                )
            }
        }
    }

    private func iconCircle(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .resizable()
            .scaledToFit()
            .frame(width: 18, height: 18)
            .foregroundStyle(Color.roomie.pine)
            .frame(width: 40, height: 40)
            .background(Color.roomie.pineContainer, in: .circle)
            .accessibilityHidden(true)
    }

    private func money(_ amount: Double) -> String { amount.currencyText(state.listing?.currency) }
}
