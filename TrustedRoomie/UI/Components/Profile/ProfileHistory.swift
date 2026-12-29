//
//  ProfileHistory.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Línea de tiempo de los departamentos donde ha vivido el usuario.
public struct ProfileHistory: View {
    public var history: [TenantResidenceHistory]

    public init(history: [TenantResidenceHistory] = []) {
        self.history = history
    }

    public var body: some View {
        if !history.isEmpty {
            ProfileSection(title: L10n.string("profile.history.title")) {
                ProfileCard {
                    ForEach(history) { item in
                        ApartmentItem(
                            topText: item.propertyName,
                            bottomText: item.period,
                            isLast: item.id == history.last?.id
                        )
                    }
                }
            }
        }
    }
}

/// Punto de la línea de tiempo, unido al siguiente salvo el último.
public struct ApartmentItem: View {
    public var topText: String
    public var bottomText: String
    public var isLast: Bool

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(topText)
                .roomieFont(.bodyStrong)
                .foregroundStyle(Color.roomie.ink)

            Text(bottomText)
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.mute)
        }
        .padding(.leading, 24)
        .padding(.bottom, isLast ? 0 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topLeading) {
            VStack(spacing: 4) {
                Circle()
                    .fill(Color.roomie.pine)
                    .frame(width: 10, height: 10)

                if !isLast {
                    Rectangle()
                        .fill(Color.roomie.line)
                        .frame(width: 2)
                }
            }
            .padding(.top, 6)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ProfileHistory(history: [
        TenantResidenceHistory(id: "1", propertyName: "Roma Norte", period: "mar 2025 – dic 2026"),
        TenantResidenceHistory(id: "2", propertyName: "Col. del Valle", period: "ene 2023 – feb 2025")
    ])
    .padding()
    .bg()
}
