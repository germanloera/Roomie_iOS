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
                    message("listing.error.load")
                    Button("common.retry") { Task { await load() } }
                        .tint(Color.roomie.pine)
                } else if let listings = vm.listings {
                    if listings.isEmpty { message("listing.manage.empty") }
                    ForEach(listings) { listing in
                        row(listing)
                    }
                } else {
                    ProgressView()
                        .padding(.vertical, 40)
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
            }
            .padding(.top, 10)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .header(
            title: L10n.string("listing.manage.title"),
            subtitle: vm.listings.map { L10n.Listing.publishedCount($0.count) }
        )
        .task(id: sessionManager?.userId) { await load() }
        .onReceive(NotificationCenter.default.publisher(for: .listingsChanged)) { _ in Task { await load() } }
    }

    private func load() async {
        await vm.load(userId: sessionManager?.userId)
    }

    private func row(_ listing: ListingWithProperty) -> some View {
        let item = listing.cardItem
        let isHidden = listing.status == .oculto

        return HStack(alignment: .top, spacing: 12) {
            Button {
                router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    ListingPhotoView(url: item.photoUrl, placeholder: "listing_place_holder", aspectRatio: 1)
                        .frame(width: 80, height: 80)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .opacity(isHidden ? 0.45 : 1)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(isHidden ? Color.roomie.mute : listing.status == .pendiente ? Color.roomie.warnFill : Color.roomie.pine)
                                .frame(width: 8, height: 8)
                            Text(listing.status?.label ?? "")
                                .roomieFont(.captionStrong)
                                .foregroundStyle(Color.roomie.mute)
                        }
                        Text(item.title)
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(isHidden ? Color.roomie.mute : Color.roomie.ink)
                            .lineLimit(2)
                        Text(item.location)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                            .lineLimit(1)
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

    private func message(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .roomieFont(.body)
            .foregroundStyle(Color.roomie.mute)
            .padding(.vertical, 24)
    }
}

#Preview {
    ManageListingScreen()
        .environment(NavigationRouter())
}
