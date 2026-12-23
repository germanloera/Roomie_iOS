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
    @Environment(\.colorScheme) private var colorScheme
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
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 13) {
                        Text("settings.notifications.channels")
                            .font(.dmSans(.extraBold, size: 13))
                            .lineSpacing(19.5 - 13)
                            .tracking(0.65)
                            .foregroundStyle(Color.roomie.mute)
                            .padding(.top, 4)

                        SwitchItem(
                            title: "settings.notifications.push",
                            subtitle: "settings.notifications.push.subtitle",
                            iconName: "settings_icon",
                            iconBackground: .clear,
                            isOn: Binding(get: { vm.pushEnabled }, set: { vm.setPush($0) })
                        )
                        .disabled(!vm.canEdit)

                        if permissions?.notificationsStatus == .denied {
                            permissionDenied
                        }

                        SwitchItem(
                            title: "settings.notifications.email",
                            subtitle: "settings.notifications.email.subtitle",
                            iconName: "settings_icon",
                            iconBackground: .clear,
                            isOn: Binding(get: { vm.emailEnabled }, set: { vm.setEmail($0) })
                        )
                        .disabled(!vm.canEdit)

                        HStack(alignment: .top, spacing: 8) {
                            Image("shield_check")
                                .renderingMode(.template)
                                .foregroundStyle(Color.roomie.pine)

                            Text("settings.notifications.disclaimer")
                                .font(.dmSans(.regular, size: 12))
                                .lineSpacing(16 - 12)
                                .foregroundStyle(Color.roomie.mute)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            Group {
                                if colorScheme == .dark {
                                    RoomiePalette.cardDarkContainerGradient
                                } else {
                                    Beige_A45_D6
                                }
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(Color.roomie.cardBorder, lineWidth: 1)
                        )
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
                .font(.dmSans(.regular, size: 12))
                .foregroundStyle(Color.roomie.mute)

            Button("permissions.settings_alert.open_settings") {
                permissions?.openAppSettings()
            }
            .font(.dmSans(.semiBold, size: 14))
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
