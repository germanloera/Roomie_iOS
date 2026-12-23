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
            ProgressView()
                .padding(.top, 80)
                .header()
                .task { await load() }
        case .notFound:
            message("listing.error.not_found")
        case .failed:
            message("listing.error.load") { phase = .loading }
        }
    }

    private func message(_ key: LocalizedStringKey, onRetry: (() -> Void)? = nil) -> some View {
        VStack(spacing: 12) {
            Text(key)
                .font(.dmSans(.regular, size: 14))
                .foregroundStyle(Color.roomie.mute)
                .multilineTextAlignment(.center)

            if let onRetry {
                Button("common.retry", action: onRetry)
                    .font(.dmSans(.semiBold, size: 14))
                    .foregroundStyle(Color.roomie.pine)
                    .buttonStyle(.plain)
            }
        }
        .padding(.top, 80)
        .header()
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
