//
//  NotificationHost.swift
//  TrustedRoomie
//

import SwiftUI
import UIKit

/// Capa sobre la navegación: abre los avisos tocados y muestra el banner de los que llegan.
/// Equivalente en SwiftUI a `NotificationHost` de Jetpack Compose (`ui.components.notifications`).
private struct NotificationHostModifier: ViewModifier {
    private static let bannerDuration: Duration = .seconds(5)

    @Environment(NavigationRouter.self) private var navigation: NavigationRouter?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var vm = NotificationHostViewModel()

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                ZStack {
                    if let banner = vm.notifier.banner {
                        NotificationBanner(message: banner.message) { vm.open(banner.message) }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .simultaneousGesture(swipeUp)
                            .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                            .id(banner.id)
                    }
                }
                .animation(.spring(duration: 0.35), value: vm.notifier.banner)
            }
            .task(id: vm.notifier.banner?.id) {
                guard let banner = vm.notifier.banner else { return }
                AccessibilityNotification.Announcement("\(banner.message.title). \(banner.message.subtitle)").post()
                do {
                    try await Task.sleep(for: Self.bannerDuration)
                    vm.notifier.dismiss()
                } catch {
                    // Llegó otro aviso, que tiene su propio tiempo
                }
            }
            .onChange(of: vm.openRequest, initial: true) { _, request in
                guard let request, let navigation else { return }
                // Un selector de archivos o una alerta taparían la pantalla que se abre
                Self.presentingController?.dismiss(animated: false)
                vm.handle(request, navigation: navigation)
            }
            .onAppear {
                vm.notifier.isBannerVisible = {
                    UIApplication.shared.applicationState == .active && Self.presentingController == nil
                }
            }
    }

    private var swipeUp: some Gesture {
        DragGesture(minimumDistance: 10).onEnded { value in
            if value.translation.height < 0 { vm.notifier.dismiss() }
        }
    }

    /// Raíz de la ventana si tiene algo del sistema encima (hoja, alerta); nil si no.
    private static var presentingController: UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        return root?.presentedViewController == nil ? nil : root
    }
}

extension View {
    func notificationHost() -> some View {
        modifier(NotificationHostModifier())
    }
}
