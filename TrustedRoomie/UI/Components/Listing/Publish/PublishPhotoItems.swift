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
        BaseCard {
            VStack(alignment: .leading, spacing: 15) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("listing.publish.photos")
                        .font(.dmSans(.semiBold, size: 14))
                        .lineSpacing(20 - 14)
                        .foregroundStyle(Color.roomie.ink)

                    Text("listing.photos.hint")
                        .font(.dmSans(.regular, size: 12))
                        .lineSpacing(16 - 12)
                        .foregroundStyle(Color.roomie.mute)
                }

                if !vm.formPhotos.isEmpty {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(Array(vm.formPhotos.enumerated()), id: \.element) { index, url in
                            thumbnail(url, number: index + 1)
                        }
                    }
                }

                BaseSimpleButton(text: "listing.publish.add_photos") {
                    isPicking = true
                }
                .formSubmitState(isEnabled: freeSlots > 0 && !vm.isLoadingPhotos, isSubmitting: vm.isLoadingPhotos)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .photosPicker(isPresented: $isPicking, selection: $selection, maxSelectionCount: max(freeSlots, 1), selectionBehavior: .ordered, matching: .images)
        .onChange(of: selection) { _, items in
            guard !items.isEmpty else { return }
            selection = []
            Task { await vm.pickPhotos(items) }
        }
    }

    private func thumbnail(_ url: String, number: Int) -> some View {
        Button {
            vm.makeCover(url)
        } label: {
            ListingPhotoView(url: url, placeholder: "listing_placeholder_small_blue", aspectRatio: 1)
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
