import SwiftUI

public struct HomeTabHeader: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(NotificationsViewModel.self) private var notificationsVM: NotificationsViewModel?

    var id: Int = -1
    /// Título y subtítulo dinámicos; por ahora solo los usa Roomies.
    var title: String?
    var subtitle: String?

    /// Solo los usa Home.
    var userName: String = ""
    var listingTitle: String = ""

    /// Solo lo usa Pagos. Sin acción no se muestra el "+".
    var onAdd: (() -> Void)?
    var addLabel: LocalizedStringKey = ""

    init(
        id: Int = -1,
        title: String? = nil,
        subtitle: String? = nil,
        userName: String = "",
        listingTitle: String = "",
        addLabel: LocalizedStringKey = "",
        onAdd: (() -> Void)? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.userName = userName
        self.listingTitle = listingTitle
        self.addLabel = addLabel
        self.onAdd = onAdd
    }

    private var unreadCount: Int { notificationsVM?.unreadCount ?? 0 }

    public var body: some View {

        HStack(alignment: .center, spacing: 12) {

            switch id {
            case HomeTabsTenantLeaseholder.home.id:

                VStack(alignment: .leading, spacing: 0) {

                    if !listingTitle.isEmpty {
                        Text(verbatim: L10n.Home.titular(listingTitle))
                            .font(.dmSans(.regular, size: 12))
                            .lineSpacing(16 - 12)
                            .lineLimit(1)
                            .foregroundStyle(Color.roomie.mute)
                    }

                    Text(verbatim: userName.isEmpty ? "" : L10n.Home.greeting(userName))
                        .font(.fraunces(.regular, size: 24))
                        .lineLimit(1)
                        .lineSpacing(30 - 24)
                        .foregroundStyle(Color.roomie.ink)
                }

                Spacer()

                HStack {
                    Button {
                        router?.navigate(to: HomeRoute.Chats)

                    } label: {
                        Image(systemName: "message")
                            .frame(width: 40.0, height: 40.0)
                            .font(.system(size: 14, weight: .semibold))
                            .glassEffect()
                    }
                    .buttonStyle(.plain)

                    Button {
                        router?.navigate(to: HomeRoute.NotificationRoute)

                    } label: {
                        Image(systemName: "bell")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 40.0, height: 40.0)
                            .glassEffect()
                            .overlay(alignment: .topTrailing) {
                                UnreadBadge(count: unreadCount)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.Notifications.openInbox(unread: unreadCount))

                }

            case HomeTabsTenantLeaseholder.payments.id:

                Text("navigation.tab.payments")
                    .font(.fraunces(.regular, size: 24))
                    .lineSpacing(30 - 24)
                    .foregroundStyle(Color.roomie.ink)

                Spacer()

                if let onAdd {
                    Button(action: onAdd) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 40.0, height: 40.0)
                            .glassEffect()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(addLabel))
                }
            case HomeTabsTenantLeaseholder.planner.id:
                Text("navigation.tab.planner")
                    .font(.fraunces(.regular, size: 24))
                    .lineSpacing(30 - 24)
                    .foregroundStyle(Color.roomie.ink)

            case HomeTabsTenantLeaseholder.roomies.id:
                VStack(alignment: .leading, spacing: 0) {
                    Text(title ?? L10n.string("navigation.tab.roomies"))
                        .font(.fraunces(.regular, size: 24))
                        .lineSpacing(30 - 24)
                        .lineLimit(1)
                        .foregroundStyle(Color.roomie.ink)

                    if let subtitle {
                        Text(subtitle)
                            .font(.dmSans(.regular, size: 12))
                            .lineSpacing(16 - 12)
                            .lineLimit(1)
                            .foregroundStyle(Color.roomie.mute)
                    }
                }

            case HomeTabsTenantLeaseholder.profile.id, HomeTabsRegistered.profile.id:

                Text("navigation.tab.profile")
                    .font(.fraunces(.regular, size: 24))
                    .lineSpacing(30 - 24)
                    .foregroundStyle(Color.roomie.ink)

                Spacer()

                Button {
                    router?.navigate(to: SettingsRoute.Settings())
                } label: {

                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 40.0, height: 40.0)
                        .glassEffect()
                }
                .buttonStyle(.plain)

            default: EmptyView()

            }

        }

        .padding(.trailing, 2)
        .frame(maxWidth: .infinity, maxHeight: 60, alignment: .leading)

    }
}
