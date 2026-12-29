//
//  ProfileSectionReview.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Reseñas que ha recibido el usuario.
public struct ProfileReviewsSection: View {
    public var reviews: [Review]

    public init(reviews: [Review]) {
        self.reviews = reviews
    }

    public var body: some View {
        ProfileSection(title: L10n.Profile.reviewsTitle(reviews.count)) {
            if reviews.isEmpty {
                ProfileCard {
                    Text("profile.reviews.empty")
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
            }

            ForEach(reviews) { review in
                ProfileCard { ProfileReviewItem(review: review) }
            }
        }
    }
}

private struct ProfileReviewItem: View {
    let review: Review

    private var author: String { review.author?.displayName ?? "" }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                InitialsAvatar(initials: author.initials())

                Text(author)
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 2) {
                    ForEach(1...5, id: \.self) { star in
                        Image(systemName: "star.fill")
                            .foregroundStyle(star <= review.stars ? Color.roomie.star : Color.roomie.line)
                    }
                }
                .font(.system(size: 13))
                .accessibilityElement()
                .accessibilityLabel(L10n.Profile.stars(review.stars))
            }

            if !review.comment.isEmpty {
                Text(review.comment)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.ink)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ProfileReviewsSection(reviews: [
        Review(id: "1", stars: 4, comment: "Muy ordenada y puntual.", author: OccupantUser(name: "Andrea Mora"))
    ])
    .padding()
    .bg()
}
