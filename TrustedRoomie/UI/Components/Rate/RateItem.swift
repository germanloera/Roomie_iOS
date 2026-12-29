//
//  RateItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Tarjeta para calificar a un roomie o compañero con avatar de iniciales, nombre, barra de estrellas y comentario opcional.
/// Equivalente en SwiftUI al composable `RateItem` de Jetpack Compose (`ui.components.rate`).
public struct RateItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var initial: String
    public var name: String
    public var role: String
    public var placeholder: String
    public var onRatingChanged: ((Float) -> Void)?
    public var onCommentChanged: ((String) -> Void)?

    @State private var rating: Float
    @State private var commentText: String = ""

    public init(
        initial: String = "M",
        name: String = "Diego Fernández",
        role: String = "",
        rating: Float = 0,
        placeholder: String = L10n.string("roomies.rate.comment_placeholder"),
        onRatingChanged: ((Float) -> Void)? = nil,
        onCommentChanged: ((String) -> Void)? = nil
    ) {
        self.initial = initial
        self.name = name
        self.role = role
        self._rating = State(initialValue: rating)
        self.placeholder = placeholder
        self.onRatingChanged = onRatingChanged
        self.onCommentChanged = onCommentChanged
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                InitialsAvatar(initials: initial, size: 52)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name)
                        .roomieFont(.heading)
                        .foregroundStyle(Color.roomie.ink)
                    if !role.isEmpty {
                        Text(role)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                    }
                }
            }
            .padding(.vertical, 8)

            FlatSection(title: L10n.string("roomies.rate.experience")) {
                Text(L10n.string("roomies.rate.stars.\(Int(rating))"))
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
                HStack(spacing: 4) {
                    ForEach(1...5, id: \.self) { star in
                        starButton(star)
                    }
                }
            }

            FlatSection(title: L10n.string("roomies.rate.comment")) {
                Input(
                    placeHolder: placeholder,
                    text: $commentText,
                    lines: 4,
                    onTextChanged: onCommentChanged
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func starButton(_ star: Int) -> some View {
        let isFilled = Float(star) <= rating
        return Button {
            rating = Float(star)
            onRatingChanged?(rating)
        } label: {
            Image(systemName: isFilled ? "star.fill" : "star")
                .font(.title2)
                .foregroundStyle(isFilled ? Color.roomie.star : Color.roomie.mute)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(isFilled ? Color.roomie.star.opacity(0.1) : Color.roomie.sand.opacity(0.5), in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(star)/5, \(L10n.string("roomies.rate.stars.\(star)"))"))
        .accessibilityAddTraits(Float(star) == rating ? .isSelected : [])
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            RateItem()
        }
        .padding()
    }
}
