//
//  TrustedRoomieApp.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI
import Orchard

@main struct MyApp: App {
    @UIApplicationDelegateAdaptor(NotificationAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var sessionManager = UserSessionManager.shared
    @State private var hasCompletedInitialStartup = false
    @AppStorage(ColorMode.storageKey) private var colorMode = ColorMode.system

    init() {
        Task {
            await SupabaseProvider.shared.initialize()
            await UserSessionManager.shared.refreshIfAuthenticated()
        }
        Orchard.loggers.append(ConsoleLogger())
    }

    var body: some Scene {
        WindowGroup {
            NavigationScreen().bg()
                .preferredColorScheme(colorMode.colorScheme)
                .environment(sessionManager)
                .task {
                    await SupabaseProvider.shared.initialize()
                    await sessionManager.refreshIfAuthenticated()
                    hasCompletedInitialStartup = true
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    guard hasCompletedInitialStartup,
                          newPhase == .active,
                          oldPhase != .active else {
                        return
                    }
                    Task {
                        await sessionManager.refreshIfAuthenticated()
                    }
                    Task {
                        await NotificationSessionSync.shared.onForeground()
                    }
                }
        }
    }
}
