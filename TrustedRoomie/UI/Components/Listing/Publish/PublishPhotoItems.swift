//
//  PublishPhotoItems.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import PhotosUI
import SwiftUI

/// Tarjeta para elegir las fotos del anuncio, quitarlas y escoger la portada, que es la primera.
/// Equivalente en SwiftUI al composable `PublishPhotoItems` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishPhotoItems: View {
    @ObservedObject public var vm: ListingViewModel
    @State private var isPicking = false
    @State private var selection: [PhotosPickerItem] = []

    private static let photoSize: CGFloat = 128

    private var freeSlots: Int { ListingViewModel.maxPhotos - vm.formPhotos.count }

    public var body: some View {
        BaseListingCardSection(label: "listing.publish.photos") {
            if vm.formPhotos.isEmpty {
                emptyState
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(Array(vm.formPhotos.enumerated()), id: \.element) { index, url in
                            thumbnail(url, number: index + 1)
                        }
                        if freeSlots > 0 { addTile }
                    }
                }
                .scrollIndicators(.hidden)

                Text("listing.photos.hint")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
            }
        }
        .photosPicker(isPresented: $isPicking, selection: $selection, maxSelectionCount: max(freeSlots, 1), selectionBehavior: .ordered, matching: .images)
        .onChange(of: selection) { _, items in
            guard !items.isEmpty else { return }
            selection = []
            Task { await vm.pickPhotos(items) }
        }
    }

    private var emptyState: some View {
        Button {
            isPicking = true
        } label: {
            VStack(spacing: 8) {
                Image(systemName: "camera")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.roomie.pine)
                    .frame(width: 48, height: 48)
                    .background(Color.roomie.pineContainer, in: .circle)
                Text("listing.publish.add_photos")
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.ink)
                Text("listing.photos.empty_hint")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
                    .multilineTextAlignment(.center)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 168)
            .dashedBorder(color: Color.roomie.pine.opacity(0.4), cornerRadius: 24)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .formSubmitState(isEnabled: !vm.isLoadingPhotos, isSubmitting: vm.isLoadingPhotos)
    }

    private var addTile: some View {
        Button {
            isPicking = true
        } label: {
            VStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                Text("listing.publish.add_photos")
                    .roomieFont(.bodyStrong)
            }
            .foregroundStyle(Color.roomie.pine)
            .padding(8)
            .frame(minWidth: Self.photoSize, minHeight: Self.photoSize)
            .dashedBorder(color: Color.roomie.pine.opacity(0.4), cornerRadius: 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .formSubmitState(isEnabled: !vm.isLoadingPhotos, isSubmitting: vm.isLoadingPhotos)
    }

    private func thumbnail(_ url: String, number: Int) -> some View {
        Button {
            vm.makeCover(url)
        } label: {
            ListingPhotoView(url: url, placeholder: "listing_placeholder_small_blue", aspectRatio: 1)
                .frame(width: Self.photoSize, height: Self.photoSize)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                // Lo recortado de una foto ancha también recibe toques y taparía a la de al lado.
                .contentShape(Rectangle())
                .overlay(alignment: .bottomLeading) {
                    if number == 1 {
                        GreenChip(text: L10n.string("listing.photos.cover"))
                            .padding(4)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(number == 1 ? L10n.string("listing.photos.cover") : L10n.Listing.makeCover(number))
        .overlay(alignment: .topTrailing) {
            Button {
                vm.removePhoto(url)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
                    .frame(width: 44, height: 44, alignment: .topTrailing)
                    .padding([.top, .trailing], 4)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.Listing.removePhoto(number))
        }
    }
}
