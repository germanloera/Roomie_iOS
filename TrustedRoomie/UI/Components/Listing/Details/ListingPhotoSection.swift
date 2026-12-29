//
//  ListingPhotoSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Sección de fotos de un listing con imagen principal y hasta cuatro imágenes secundarias.
/// Equivalente en SwiftUI al composable `ListingPhotoSection` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingPhotoSection: View {
    /// Direcciones de las fotos, con la portada primero. Sin fotos se muestra la imagen genérica.
    public var photoUrls: [String]
    @State private var page = 0
    public init(photoUrls: [String]) {
        self.photoUrls = photoUrls
    }

    public var body: some View {
        if photoUrls.count > 1 {
            TabView(selection: $page) {
                ForEach(Array(photoUrls.enumerated()), id: \.offset) { index, url in
                    ListingPhotoView(url: url, placeholder: "listing_placeholder_large").tag(index)
                }
            }
            .tabViewStyle(.page)
            .aspectRatio(1.7, contentMode: .fit)
            .overlay(alignment: .bottomTrailing) {
                Text(verbatim: "\(page + 1) / \(photoUrls.count)")
                    .roomieFont(.captionStrong)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.6), in: .capsule)
                    .padding(12)
                    .accessibilityHidden(true)
            }
        } else {
            ListingPhotoView(url: photoUrls.first, placeholder: "listing_placeholder_large")
        }
    }
}

/// Foto remota con proporción fija; muestra la imagen genérica mientras carga o si falla.
struct ListingPhotoView: View {
    let url: String?
    let placeholder: String
    var aspectRatio: CGFloat = 1.7

    var body: some View {
        Color.clear
            .aspectRatio(aspectRatio, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .overlay {
                AsyncImage(url: url.flatMap(URL.init(string:))) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Image(placeholder).resizable().scaledToFill()
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

public typealias ListingPhotosSection = ListingPhotoSection

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack {
            ListingPhotoSection(photoUrls: [])
        }
        .padding()
    }
}
