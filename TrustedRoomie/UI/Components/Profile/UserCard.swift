//
//  UserCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Encabezado del perfil: identidad, cifras y accesos a datos y privacidad.
public struct UserCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var user: User
    public var role: UserRole
    /// Zona de la casa donde vive, si tiene.
    public var zone: String
    /// Sin reseñas llega nil.
    public var averageRating: Double?
    /// nil mientras no han cargado.
    public var reviewCount: Int?

    private var nickname: String {
        let nickname = user.nickname.orEmpty.trimmingCharacters(in: .whitespacesAndNewlines)
        return nickname == user.name.split(separator: " ").first.map(String.init) ? "" : nickname
    }

    private var roleText: String {
        switch role {
        case .leaseholder: L10n.string("profile.role.leaseholder")
        case .tenant: zone.isEmpty ? role.label : L10n.Profile.tenantIn(zone)
        case .registered, .new: L10n.string("profile.role.registered")
        }
    }

    private var status: String {
        switch role {
        case .leaseholder: role.label
        case .tenant: L10n.string("profile.status.active")
        case .registered, .new: L10n.string("profile.status.ready")
        }
    }

    public var body: some View {
        VStack(spacing: 20) {
            identity

            HStack(alignment: .top, spacing: 0) {
                stat(averageRating.map { String(format: "%.1f", $0) } ?? "—", "profile.stats.rating")
                separator
                stat(reviewCount.map(String.init) ?? "—", reviewCount == 1 ? "profile.stats.review" : "profile.stats.reviews")
                separator
                stat(status, "profile.stats.status", color: Color.roomie.pine)
            }
            .fixedSize(horizontal: false, vertical: true)

            // Con texto grande los botones no caben en una fila.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { actions }
                VStack(spacing: 10) { actions }
            }

            Rectangle()
                .fill(Color.roomie.line)
                .frame(height: 1)
        }
    }

    private var identity: some View {
        HStack(spacing: 16) {
            InitialsAvatar(initials: user.name.initials(), size: 74)
                .overlay(alignment: .bottomTrailing) {
                    if user.verified {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Color.roomie.pineFill, in: Circle())
                            .padding(2)
                            .background(Color.roomie.paper, in: Circle())
                            .accessibilityHidden(true)
                    }
                }

            VStack(alignment: .leading, spacing: 4) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { names }
                    VStack(alignment: .leading, spacing: 4) { names }
                }

                Text(roleText)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)

                if user.verified {
                    Chip(text: "settings.privacy.identity_verified", systemIcon: "checkmark.shield")
                        .font(.caption)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var names: some View {
        Text(user.name)
            .roomieFont(.title)
            .foregroundStyle(Color.roomie.ink)

        if !nickname.isEmpty {
            Text(verbatim: "“\(nickname)”")
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 2)
                .background(Color.roomie.sand, in: Capsule())
        }
    }

    @ViewBuilder
    private var actions: some View {
        BaseSimpleButton(text: "profile.edit_data", textColor: Color.roomie.ink, systemIcon: "person") {
            router?.navigate(to: SettingsRoute.PersonalInfoScreen())
        }
        BaseSimpleButton(text: "settings.privacy.title", textColor: Color.roomie.ink, systemIcon: "lock") {
            router?.navigate(to: SettingsRoute.PrivacyScreen())
        }
    }

    private var separator: some View {
        Rectangle()
            .fill(Color.roomie.line)
            .frame(width: 1)
    }

    private func stat(_ value: String, _ label: LocalizedStringKey, color: Color? = nil) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .roomieFont(.heading)
                .foregroundStyle(color ?? Color.roomie.ink)

            Text(label)
                .roomieFont(.caption)
                .foregroundStyle(color ?? Color.roomie.mute)
        }
        // Tres columnas fijas: con texto grande se encoge antes que cortar palabras.
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    UserCard(
        user: User(name: "Mariana Ruiz", nickname: "Mar", verified: true),
        role: .leaseholder,
        zone: "Roma Norte",
        averageRating: 5,
        reviewCount: 1
    )
    .padding()
    .bg()
}
