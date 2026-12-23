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

    var body: some View {
        List {
            ForEach(vm.notifications) { item in
                NotificationItemCard(
                    title: item.title,
                    message: item.subtitle,
                    isUnread: !item.isRead,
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
                .listRowInsets(EdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
        .refreshable { await vm.load() }
        .overlay { if vm.notifications.isEmpty { placeholder } }
        .errorAlert($vm.errorMessage)
    }

    @ViewBuilder
    private var placeholder: some View {
        if vm.isLoading {
            ProgressView()
        } else {
            VStack(spacing: 8) {
                Text(vm.loadFailed ? "notifications.error.load" : "notifications.empty.title")
                    .font(.fraunces(.semiBold, size: 20))
                    .foregroundStyle(Color.roomie.ink)

                if vm.loadFailed {
                    Button("common.retry") { Task { await vm.load() } }
                        .font(.dmSans(.semiBold, size: 14))
                        .foregroundStyle(Color.roomie.pine)
                        .buttonStyle(.plain)
                } else {
                    Text("notifications.empty.desc")
                        .font(.dmSans(.regular, size: 14))
                        .foregroundStyle(Color.roomie.mute)
                }
            }
            .multilineTextAlignment(.center)
        }
    }
}
