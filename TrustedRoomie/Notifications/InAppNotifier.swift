//
//  InAppNotifier.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Lleva los avisos al banner que se ve con la app abierta.
@Observable
@MainActor
public final class InAppNotifier {
    public static let shared = InAppNotifier()

    public struct Banner: Identifiable, Equatable {
        public let id = UUID()
        public let message: PushMessage
    }

    public private(set) var banner: Banner?

    /// Lo asigna `NotificationHost`: el banner se vería ahora mismo.
    @ObservationIgnored public var isBannerVisible: () -> Bool = { false }

    public init() {}

    /// Devuelve false si el banner no se puede ver; entonces debe avisar el sistema.
    public func show(_ message: PushMessage) -> Bool {
        guard isBannerVisible() else { return false }
        banner = Banner(message: message)
        return true
    }

    public func dismiss() {
        banner = nil
    }
}
