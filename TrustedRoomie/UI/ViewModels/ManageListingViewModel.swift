//
//  ManageListingViewModel.swift
//  TrustedRoomie
//

import Foundation
import Observation

/// Anuncios publicados por el titular.
@Observable
@MainActor
public final class ManageListingViewModel {
    /// nil hasta que termina la primera carga.
    public private(set) var listings: [ListingWithProperty]?
    public private(set) var loadFailed = false

    /// Solo los visibles; nil hasta que termina la primera carga.
    public var publishedCount: Int? { listings?.count { $0.status == .disponible } }

    private let repository: any SupabaseRepositoryProtocol

    public init(repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared) {
        self.repository = repository
    }

    public func load(userId: String?) async {
        guard let userId else { return }
        loadFailed = false
        do {
            // La base guarda el id en minúsculas y Auth lo entrega en mayúsculas.
            listings = try await repository.getOwnListings(userId: userId.lowercased())
        } catch {
            guard !Task.isCancelled else { return }
            e("ManageListingViewModel -> load", error: error)
            loadFailed = true
        }
    }
}
