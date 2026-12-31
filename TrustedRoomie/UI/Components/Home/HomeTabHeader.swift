import SwiftUI

public struct HomeTabHeader: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(NotificationsViewModel.self) private var notificationsVM: NotificationsViewModel?
    @Environment(RoomiesViewModel.self) private var roomiesVM: RoomiesViewModel?

    var id: Int = -1

    /// Solo lo usa Home.
    var userName: String = ""

    /// Solo lo usan Pagos y Agenda. Sin acción no se muestra el "+".
    var addLabel: LocalizedStringKey = ""
    var onAdd: (() -> Void)?

    private var unreadCount: Int { notificationsVM?.unreadCount ?? 0 }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            switch id {
            case HomeTabsTenantLeaseholder.home.id:
                heading(userName.isEmpty ? "" : L10n.Home.greeting(userName))

                iconButton("message", label: "chats.title") {
                    router?.navigate(to: HomeRoute.Chats)
                }

                iconButton("bell", label: "navigation.tab.notifications") {
                    router?.navigate(to: HomeRoute.NotificationRoute)
                }
                .overlay(alignment: .topTrailing) {
                    UnreadBadge(count: unreadCount)
                }
                .accessibilityLabel(L10n.Notifications.openInbox(unread: unreadCount))

            case HomeTabsTenantLeaseholder.payments.id:
                heading(L10n.string("navigation.tab.payments"))
                addButton

            case HomeTabsTenantLeaseholder.planner.id:
                heading(L10n.string("navigation.tab.planner"))
                addButton

            case HomeTabsTenantLeaseholder.roomies.id:
                let name = roomiesVM?.property?.name ?? ""
                heading(name.isEmpty ? L10n.string("navigation.tab.roomies") : name, lineLimit: 2)

            case HomeTabsTenantLeaseholder.profile.id, HomeTabsRegistered.profile.id:
                Text("navigation.tab.profile")
                    .roomieFont(.title)
                    .foregroundStyle(Color.roomie.ink)

                Spacer()

                iconButton("slider.horizontal.3", label: "settings.preferences.screen_title") {
                    router?.navigate(to: SettingsRoute.Settings())
                }

            default: EmptyView()
            }
        }
        .padding(.trailing, 2)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
    }

    /// Rol y zona de la casa sobre el título.
    private func heading(_ title: String, lineLimit: Int = 1) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let roomiesVM, let property = roomiesVM.property {
                Text(verbatim: [
                    L10n.string(roomiesVM.isTitular ? "roomies.chip.titular" : "roomies.chip.tenant"),
                    property.location
                ].filter { !$0.isEmpty }.joined(separator: " · "))
                    .roomieFont(.section)
                    .lineLimit(1)
                    .foregroundStyle(Color.roomie.mute)
            }

            Text(verbatim: title)
                .roomieFont(.title)
                .lineLimit(lineLimit)
                .foregroundStyle(Color.roomie.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var addButton: some View {
        if let onAdd {
            iconButton("plus", label: addLabel, action: onAdd)
        }
    }

    private func iconButton(_ icon: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .frame(width: 40, height: 40)
                .glassEffect()
                // Área táctil de 44 puntos sin mover el encabezado.
                .contentShape(Rectangle().inset(by: -2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}
