//
//  NotificationsScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla de configuración de notificaciones y canales de avisos del usuario.
/// Equivalente en SwiftUI al composable `NotificationsScreen` de Jetpack Compose (`ui.screen.settings`).
@MainActor
public struct NotificationsScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(PermissionManager.self) private var permissions: PermissionManager?
    @State private var vm = NotificationSettingsViewModel()

    public var onBackTap: (() -> Void)?

    public init(onBackTap: (() -> Void)? = nil) {
        self.onBackTap = onBackTap
    }

    public var body: some View {
       VStack {
            VStack(alignment: .leading, spacing: 10) {
                Text("settings.notifications.description")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        Text("settings.notifications.channels")
                            .roomieFont(.section)
                            .foregroundStyle(Color.roomie.mute)
                            .padding(.top, 4)

                        SwitchItem(
                            title: "settings.notifications.push",
                            subtitle: "settings.notifications.push.subtitle",
                            iconName: "outline_notifications_24",
                            isOn: Binding(get: { vm.pushEnabled }, set: { vm.setPush($0) })
                        )
                        .disabled(!vm.canEdit)

                        if permissions?.notificationsStatus == .denied {
                            permissionDenied
                        }

                        SwitchItem(
                            title: "settings.notifications.email",
                            subtitle: "settings.notifications.email.subtitle",
                            iconName: "outline_mail_24",
                            isOn: Binding(get: { vm.emailEnabled }, set: { vm.setEmail($0) })
                        )
                        .disabled(!vm.canEdit)

                        HStack(alignment: .top, spacing: 8) {
                            Image("shield_check")
                                .renderingMode(.template)
                                .foregroundStyle(Color.roomie.pine)

                            Text("settings.notifications.disclaimer")
                                .roomieFont(.caption)
                                .foregroundStyle(Color.roomie.mute)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.top, 16)
                    }
                    .padding(.bottom, 20)
                }
                .scrollIndicators(.hidden)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .errorAlert($vm.errorMessage)
        .task { await vm.load() }
    }

    /// iOS solo permite pedir el permiso una vez; después se cambia en Ajustes.
    private var permissionDenied: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("settings.notifications.permission_denied")
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.mute)

            Button("permissions.settings_alert.open_settings") {
                permissions?.openAppSettings()
            }
            .roomieFont(.bodyStrong)
            .foregroundStyle(Color.roomie.pine)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public typealias NotificationScreen = NotificationsScreen

#Preview {
    NavigationStack {
        NotificationsScreen()
    }
    .environment(NavigationRouter())
}
