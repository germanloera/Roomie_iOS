//
//  ListingLoaderScreen.swift
//  TrustedRoomie
//

import SwiftUI

/// Carga un anuncio por su id y muestra su detalle. Se usa al abrir un aviso, que solo trae el id.
@MainActor
public struct ListingLoaderScreen: View {
    private enum Phase {
        case loading
        case loaded(ListingWithProperty)
        case notFound
        case failed
    }

    @State private var phase: Phase = .loading
    private let id: String
    private let repository: any SupabaseRepositoryProtocol

    public init(id: String, repository: any SupabaseRepositoryProtocol = SupabaseRepository.shared) {
        self.id = id
        self.repository = repository
    }

    public var body: some View {
        switch phase {
        case .loaded(let listing):
            ListingDetailScreen(id: id, listing: listing)
        case .loading:
            DashboardSkeleton(loadingText: L10n.string("listing.loading"))
                .padding(.top, 20)
                .header()
                .task { await load() }
        case .notFound:
            Text("listing.error.not_found")
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.center)
                .padding(.top, 80)
                .header()
        case .failed:
            LoadErrorNotice(text: "listing.error.load", spacing: 8) { phase = .loading }
                .padding(.top, 20)
                .header()
        }
    }

    private func load() async {
        do {
            phase = try await repository.getListing(id: id).map { .loaded($0) } ?? .notFound
        } catch {
            guard !Task.isCancelled else { return }
            e("ListingLoaderScreen -> load", error: error)
            phase = .failed
        }
    }
}
