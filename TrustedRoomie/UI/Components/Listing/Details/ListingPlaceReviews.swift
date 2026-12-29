//
//  ListingPlaceReviews.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Sección que muestra la información del titular del alojamiento y las reseñas de los huéspedes.
/// Equivalente en SwiftUI al composable `ListingPlaceReviews` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingPlaceReviews: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var owner: ListingOwner?
    public var reviews: [ListingReview]
    public var placeName: String

    public init(owner: ListingOwner?, reviews: [ListingReview], placeName: String) {
        self.owner = owner
        self.reviews = reviews
        self.placeName = placeName
    }

    public var body: some View {
        if owner != nil || !reviews.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.Listing.ownerAndReviews(reviews.count).uppercased())
                    .roomieFont(.section)
                    .foregroundStyle(Color.roomie.mute)

                if let owner {
                    ListingTenantReview(name: owner.displayName, isVerified: owner.verified)
                }

                ForEach(reviews) { review in
                    ListingReviewCard(
                        author: review.author?.displayName ?? "",
                        target: target(of: review),
                        rating: Float(review.stars),
                        comment: review.comment
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 10)
        }
    }

    private func target(of review: ListingReview) -> String {
        guard review.targetType == .titular, let owner else { return placeName }
        return owner.displayName
    }
}

/// Tarjeta que muestra el avatar, nombre e indicador de verificación del titular.
/// Equivalente en SwiftUI al composable `ListingTenantReview` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingTenantReview: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var name: String
    public var isVerified: Bool

    public init(
        name: String,
        isVerified: Bool
    ) {
        self.name = name
        self.isVerified = isVerified
    }

    public var body: some View {
        BaseCard {
            HStack(alignment: .center, spacing: 12) {
                InitialsAvatar(initials: name.initials(), size: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    if isVerified {
                        HStack(spacing: 4) {
                            Image("shield_check")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 13, height: 13)

                            Text("listing.detail.verified_owner")
                                .roomieFont(.caption)
                                .foregroundStyle(Color.roomie.mute)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Tarjeta de reseña individual con calificación con estrellas y comentario.
/// Equivalente en SwiftUI al composable `ListingReviewCard` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingReviewCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var author: String
    public var target: String
    public var rating: Float
    public var comment: String
    public var onRatingChanged: ((Float) -> Void)?

    public init(
        author: String = "Andrea M.",
        target: String = "Mariana Ruiz",
        rating: Float = 4.0,
        comment: String = L10n.string("sample.review_comment"),
        onRatingChanged: ((Float) -> Void)? = nil
    ) {
        self.author = author
        self.target = target
        self.rating = rating
        self.comment = comment
        self.onRatingChanged = onRatingChanged
    }

    private var highlightedText: AttributedString {
        let fullText = L10n.Listing.reviewAuthor(author, about: target)
        return fullText.highlight(words: [author], color: Color.roomie.ink)
    }

    public var body: some View {
        BaseCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center) {
                    BasicText(highlightedText)
                        .roomieFont(.captionStrong)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    StarRatingBar(rating: rating) { newRating in
                        onRatingChanged?(newRating)
                    }
                }
                .frame(maxWidth: .infinity)

                Text(comment)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.ink.opacity(0.8))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        ScrollView {
            ListingPlaceReviews(
                owner: ListingOwner(name: "Mariana Ruiz", verified: true),
                reviews: [
                    ListingReview(id: "1", stars: 4, comment: "Depa cálido.", author: OccupantUser(name: "Andrea M."))
                ],
                placeName: "Roma Norte"
            )
            .padding()
        }
    }
}
