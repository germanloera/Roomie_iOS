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

    private var freeSlots: Int { ListingViewModel.maxPhotos - vm.formPhotos.count }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let cover = vm.formPhotos.first {
                thumbnail(cover, number: 1, aspectRatio: 1.8)

                if vm.formPhotos.count > 1 {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(Array(vm.formPhotos.enumerated().dropFirst()), id: \.element) { index, url in
                            thumbnail(url, number: index + 1, aspectRatio: 1)
                        }
                    }
                }

                BaseSimpleButton(text: "listing.publish.add_photos") {
                    isPicking = true
                }
                .formSubmitState(isEnabled: freeSlots > 0 && !vm.isLoadingPhotos, isSubmitting: vm.isLoadingPhotos)

                Text("listing.photos.hint")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
            } else {
                emptyState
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

    private func thumbnail(_ url: String, number: Int, aspectRatio: CGFloat) -> some View {
        Button {
            vm.makeCover(url)
        } label: {
            ListingPhotoView(url: url, placeholder: "listing_placeholder_small_blue", aspectRatio: aspectRatio)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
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
