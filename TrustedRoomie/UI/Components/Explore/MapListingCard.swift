//
//  MapListingCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Tarjeta de anuncio destacada para la vista de mapa y explorador con portada grande e información compacta.
/// Equivalente en SwiftUI al composable `MapListingCard` de Jetpack Compose (`ui.components.explore`).
public struct MapListingCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(\.dynamicTypeSize) private var typeSize

    public var item: ListingCardItem
    public var pillText: String
    public var action: (() -> Void)?

    public init(
        item: ListingCardItem,
        pillText: String = L10n.string("common.available"),
        action: (() -> Void)? = nil
    ) {
        self.item = item
        self.pillText = pillText
        self.action = action
    }

    public var body: some View {
        Button {
            action?()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                ListingPhotoView(url: item.photoUrl, placeholder: "listing_placeholder_large")
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(alignment: .top) {
                        let layout = typeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading))
                            : AnyLayout(HStackLayout())
                        layout {
                            GreenChip(text: pillText)
                            if !typeSize.isAccessibilitySize { Spacer() }
                            if !item.roommateCount.isEmpty {
                                Chip(
                                    text: item.roommateCount,
                                    color: Color.roomie.pineContainer,
                                    textColor: Color.roomie.chipGreenText
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(item.price)
                            .roomieFont(.heading)
                            .foregroundStyle(Color.roomie.pine)
                        Text("listing.price.per_month_suffix")
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                    }

                    Text(item.title)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)
                        .lineLimit(1)

                    if !item.description.isEmpty {
                        Text(item.description)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    HStack(spacing: 4) {
                        Image("outline_location_on_24")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 12, height: 12)
                            .foregroundStyle(Color.roomie.clay)
                        Text(item.location)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                    }
                }
            }
            .flatRow()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        MapListingCard(
            item: ListingCardItem(
                title: "Cuarto luminoso en la Roma Norte",
                location: "Roma Norte, CDMX",
                price: "$6,500",
                roommateCount: "4 roomies",
                description: "12 m2, baño propio"
            )
        )
        .padding()
    }
}
