//
//  ProfileSectionReview.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección que muestra la lista de reseñas recibidas por el usuario en su perfil.
/// Equivalente en SwiftUI al composable `ProfileReviewsSection` de Jetpack Compose (`ui.components.profile`).
public struct ProfileReviewsSection: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    public var reviews : [Review] = []

    public var title: String


    public init(
        reviews :[Review],
        title: String = L10n.string("profile.reviews.title")
    ) {
        self.reviews = reviews
        self.title = title
    }

    public var body: some View {
        
        if !self.reviews.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title.uppercased())
                    .font(.dmSans(.extraBold, size: 13))
                    .lineSpacing(19.5 - 13)
                    .kerning(0.65)
                    .foregroundStyle(Color.roomie.mute)
                
                ForEach(self.reviews.enumerated(), id: \.element.id) { index, item in
                    ListingReviewCard()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
        }
    }
}
