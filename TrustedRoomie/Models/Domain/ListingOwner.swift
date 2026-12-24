//
//  ListingOwner.swift
//  TrustedRoomie
//

import Foundation

/// Datos del titular que se muestran en el detalle de un anuncio.
nonisolated public struct ListingOwner: Codable, Hashable, Sendable {
    public var name: String
    public var nickname: String?
    public var verified: Bool

    public init(name: String, nickname: String? = nil, verified: Bool = false) {
        self.name = name
        self.nickname = nickname
        self.verified = verified
    }

    /// Apodo del titular, o su nombre si no tiene.
    @MainActor
    public var displayName: String {
        nickname.isBlank ? name : nickname.orEmpty
    }
}
