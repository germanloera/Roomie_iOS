//
//  ManageListingScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pantalla para gestionar los anuncios y publicaciones de alojamiento del titular.
/// Equivalente en SwiftUI al composable `ManageListingScreen` de Jetpack Compose (`ui.screen.listing`).
@MainActor
public struct ManageListingScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var vm = ManageListingViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            LazyVStack(alignment: .center, spacing: 8) {
                Text("listing.manage.description")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if vm.loadFailed {
                    LoadErrorNotice(text: "listing.error.load", spacing: 8) { await load() }
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let listings = vm.listings, !listings.isEmpty {
                    ForEach(listings) { listing in
                        row(listing)
                    }
                    Button {
                        router?.navigate(to: HomeRoute.ProfilePublishPlace())
                    } label: {
                        Label("listing.manage.create_another", systemImage: "plus")
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(Color.roomie.pine)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .dashedBorder(color: Color.roomie.pine.opacity(0.4), cornerRadius: 16)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 12)
                } else if !vm.loadFailed {
                    if vm.listings == nil {
                        DashboardSkeleton(loadingText: L10n.string("listing.loading"))
                            .padding(.top, 12)
                    } else {
                        NoListingsView { router?.navigate(to: HomeRoute.ProfilePublishPlace()) }
                    }
                }
            }
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .header(
            title: L10n.string("listing.manage.title"),
            subtitle: vm.publishedCount.map(L10n.Listing.publishedCount)
        )
        .task(id: sessionManager?.userId) { await load() }
        .onReceive(NotificationCenter.default.publisher(for: .listingsChanged)) { _ in Task { await load() } }
    }

    private func load() async {
        await vm.load(userId: sessionManager?.userId)
    }

    private func row(_ listing: ListingWithProperty) -> some View {
        let item = listing.cardItem
        // Un anuncio lleno también llega como oculto.
        let isHidden = listing.status == .oculto

        // Con letra de accesibilidad "Editar" va debajo para dejarle el ancho al texto.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))

        return layout {
            Button {
                router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    ListingPhotoView(url: item.photoUrl, placeholder: "listing_place_holder", aspectRatio: 1)
                        .frame(width: 80, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .opacity(isHidden ? 0.45 : 1)

                    VStack(alignment: .leading, spacing: 2) {
                        statusChip(listing)
                        Text(item.title)
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(isHidden ? Color.roomie.mute : Color.roomie.ink)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        Text(item.location)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        Text("\(Text(item.price).font(RoomieTextStyle.bodyStrong.font).foregroundStyle(Color.roomie.pine))\(Text("listing.price.per_month_suffix").foregroundStyle(Color.roomie.mute))")
                            .roomieFont(.caption)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                router?.navigate(to: HomeRoute.EditListing(id: listing.id.orEmpty))
            } label: {
                Text("common.edit")
                    .roomieFont(.captionStrong)
                    .foregroundStyle(Color.roomie.onPineContainer)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.roomie.pineContainer, in: .capsule)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .flatRow()
    }

    @ViewBuilder
    private func statusChip(_ listing: ListingWithProperty) -> some View {
        if listing.isFull {
            Chip(text: "listing.status.full", color: Color.roomie.sand, textColor: Color.roomie.ink)
        } else {
            switch listing.status {
            case .disponible: GreenChip(text: "listing.manage.visible")
            case .pendiente: Chip(text: "common.pending", color: Color.roomie.sand, textColor: Color.roomie.ink)
            case .oculto: Chip(text: "listing.status.hidden", color: Color.roomie.sand, textColor: Color.roomie.ink)
            case nil: EmptyView()
            }
        }
    }
}

private struct NoListingsView: View {
    let onPublish: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text("listing.manage.empty")
                .roomieFont(.heading)
                .foregroundStyle(Color.roomie.ink)
                .accessibilityAddTraits(.isHeader)
            Text("listing.manage.empty_help")
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.mute)
            GreenCTAButton(text: "listing.publish.submit", onTap: onPublish)
                .padding(.top, 8)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

#Preview("Sin anuncios") {
    NoListingsView {}
        .padding()
        .bg()
}

#Preview {
    ManageListingScreen()
        .environment(NavigationRouter())
}
