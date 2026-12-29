//
//  NotificationsTab.swift
//  TrustedRoomie
//

import SwiftUI

/// Bandeja de avisos. Es pestaña para REGISTERED y pantalla (`HomeRoute.NotificationRoute`) para los demás.
/// Equivalente en SwiftUI al composable `NotificationsTab` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct NotificationsTab: View {
    @Environment(NotificationsViewModel.self) private var vm: NotificationsViewModel?

    public var body: some View {
        ZStack {
            if let vm { NotificationsTabContent(vm: vm) }
        }
        .screenFrame()
        .bg()
        .task { await vm?.load() }
    }
}

/// Lista de avisos con sus estados de carga, vacío y error.
struct NotificationsTabContent: View {
    @Bindable var vm: NotificationsViewModel

    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @State private var filter = NotificationFilter.all

    var body: some View {
        list.errorAlert($vm.errorMessage)
    }

    /// Sin casa no hay avisos de pagos ni del hogar que separar.
    private var filters: [NotificationFilter] {
        sessionManager?.userRole == .registered ? [.all, .unread] : NotificationFilter.allCases
    }

    private var list: some View {
        let items = vm.notifications(filter)
        let unread = items.filter { !$0.isRead }
        let read = items.filter(\.isRead)
        return List {
            if !vm.notifications.isEmpty {
                FilterChips(filters: filters, selection: $filter, label: \.label).plainListRow()
            }
            if filter == .all, !unread.isEmpty, !read.isEmpty {
                RoomieSectionHeader(text: "notifications.section.recent").plainListRow()
                rows(unread)
                RoomieSectionHeader(text: "notifications.section.earlier").plainListRow()
                rows(read)
            } else {
                rows(items)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .refreshable { await vm.load() }
        .overlay {
            if vm.notifications.isEmpty {
                placeholder
            } else if items.isEmpty {
                Text("notifications.filter.empty")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
            }
        }
    }

    private func rows(_ items: [Notification]) -> some View {
        ForEach(items) { item in
            NotificationItemCard(
                title: item.title,
                message: item.subtitle,
                isUnread: !item.isRead,
                time: item.createdAt.localTimeOrDate,
                iconName: item.kind.spec.icon
            ) {
                vm.open(item)
            }
            // VoiceOver ofrece estos botones como acciones de la fila
            .swipeActions(edge: .trailing) {
                Button("common.delete", systemImage: "trash", role: .destructive) { vm.delete(id: item.id) }
            }
            .swipeActions(edge: .leading) {
                if !item.isRead {
                    Button("notifications.action.mark_read", systemImage: "envelope.open") {
                        vm.markAsRead(id: item.id)
                    }
                    .tint(Color.roomie.pine)
                }
            }
            .plainListRow()
        }
    }

    @ViewBuilder
    private var placeholder: some View {
        if vm.isLoading {
            ProgressView()
        } else {
            VStack(spacing: 8) {
                Text(vm.loadFailed ? "notifications.error.load" : "notifications.empty.title")
                    .roomieFont(.heading)
                    .foregroundStyle(Color.roomie.ink)

                if vm.loadFailed {
                    Button("common.retry") { Task { await vm.load() } }
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.pine)
                        .buttonStyle(.plain)
                } else {
                    Text("notifications.empty.desc")
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                }
            }
            .multilineTextAlignment(.center)
        }
    }
}

private extension View {
    /// Quita los márgenes, el fondo y el divisor propios de `List`.
    func plainListRow() -> some View {
        listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
