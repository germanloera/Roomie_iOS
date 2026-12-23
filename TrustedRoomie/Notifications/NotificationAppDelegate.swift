//
//  NotificationAppDelegate.swift
//  TrustedRoomie
//

import UIKit
import UserNotifications
import FirebaseCore
import FirebaseMessaging

/// Recibe de Firebase e iOS y delega. Sin lógica propia.
public final class NotificationAppDelegate: NSObject, UIApplicationDelegate {

    /// iOS da unos 30 segundos a una acción que no abre la app.
    private static let actionTimeout: Duration = .seconds(20)

    public func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Sin el archivo, `configure()` cerraría la app; así solo se queda sin push.
        let hasFirebase = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
        if hasFirebase {
            FirebaseApp.configure()
            Messaging.messaging().delegate = self
        } else {
            e("Falta GoogleService-Info.plist: la app funcionará sin push")
        }

        // Antes de que termine el arranque, o se pierde el toque con la app cerrada.
        UNUserNotificationCenter.current().delegate = self
        NotificationPresenter.shared.registerCategory()
        if hasFirebase { application.registerForRemoteNotifications() }

        NotificationSessionSync.shared.start()
        return true
    }

    public func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        guard FirebaseApp.app() != nil else { return }
        Messaging.messaging().apnsToken = deviceToken
    }

    public func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: any Error
    ) {
        e("APNs rechazó el registro", error: error)
    }
}

// MARK: - Firebase

extension NotificationAppDelegate: MessagingDelegate {
    public func messaging(_ messaging: Messaging, didReceiveRegistration installationId: String?) {
        Task { await PushTokenManager.shared.onRegistered(installationId: installationId) }
    }
}

// MARK: - Avisos del sistema

extension NotificationAppDelegate: UNUserNotificationCenterDelegate {
    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let message = PushMessage(userInfo: notification.request.content.userInfo)
        Task { completionHandler(await PushHandler.shared.handle(message)) }
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let message = PushMessage(userInfo: response.notification.request.content.userInfo)

        switch response.actionIdentifier {
        case UNNotificationDefaultActionIdentifier:
            NotificationRouter.shared.open(message)
            completionHandler()
        case NotificationPresenter.markReadAction:
            Task {
                await markAsRead(message)
                // iOS puede suspender la app en cuanto se llama
                completionHandler()
            }
        default:
            completionHandler()
        }
    }

    private func markAsRead(_ message: PushMessage) async {
        guard let id = message.notificationId else { return }
        do {
            try await withTimeout(Self.actionTimeout) {
                try await NotificationRepositoryImpl.shared.markAsRead(id: id)
            }
        } catch {
            e("Marcar como leída", error: error)
        }
    }
}
