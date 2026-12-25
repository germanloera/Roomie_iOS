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

    public init(photoUrls: [String]) {
        self.photoUrls = photoUrls
    }

    public var body: some View {
        VStack(alignment: .center, spacing: 8) {
            ListingPhotoView(url: photoUrls.first, placeholder: "listing_placeholder_large")

            if photoUrls.count > 1 {
                HStack(spacing: 8) {
                    ForEach(Array(photoUrls.dropFirst().prefix(4).enumerated()), id: \.offset) { _, url in
                        ListingPhotoView(url: url, placeholder: "listing_placeholder_small_green")
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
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
