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
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if vm.loadFailed {
                    message("listing.error.load")
                    Button("common.retry") { Task { await load() } }
                        .tint(Color.roomie.pine)
                } else if let listings = vm.listings {
                    if listings.isEmpty { message("listing.manage.empty") }
                    ForEach(listings) { listing in
                        ExploreListingCard(
                            item: ListingCardItem(
                                title: listing.name.orEmpty,
                                location: listing.zone.orEmpty,
                                price: listing.price.orZero.currencyText(listing.currency),
                                roommateCount: listing.roomsCount.map(L10n.Listing.bedroomsCount) ?? "",
                                photoUrl: listing.coverPhotoUrl
                            ),
                            pillText: listing.status?.label ?? ""
                        ) {
                            router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
                        }
                    }
                } else {
                    ProgressView()
                        .padding(.vertical, 40)
                }

                BaseSimpleButton(
                    text: "listing.manage.create_another",
                    borderColor: Color.roomie.sand,
                    iconName: "outline_add_24"
                ) {
                    router?.navigate(to: HomeRoute.ProfilePublishPlace())
                }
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

    private func message(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.dmSans(.regular, size: 14))
            .foregroundStyle(Color.roomie.mute)
            .padding(.vertical, 24)
    }
}

#Preview {
    ManageListingScreen()
        .environment(NavigationRouter())
}
