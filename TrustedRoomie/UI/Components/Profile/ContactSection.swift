//
//  ContactSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Teléfono del usuario y sus contactos de emergencia.
public struct ProfileContactSection: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var phone: String
    public var emergencyContacts: [EmergencyContact]

    private let emergencyTitle = Color.dynamic(light: Color.roomie.clayFill, dark: RoomiePalette.clayPrimaryDark)

    /// Los contactos sin teléfono no se muestran.
    public init(phone: String?, emergencyContacts: [EmergencyContact]) {
        self.phone = phone.orEmpty
        self.emergencyContacts = emergencyContacts.filter { !$0.phone.isEmpty }
    }

    public var body: some View {
        ProfileSection(
            title: L10n.string("settings.personal_info.contact_title"),
            onEdit: { router?.navigate(to: SettingsRoute.PersonalInfoScreen()) }
        ) {
            ProfileCard {
                VStack(spacing: 12) {
                    phoneRow
                    emergency
                }
            }
        }
    }

    private var phoneRow: some View {
        line {
            Label("settings.personal_info.phone", systemImage: "phone")
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.mute)
        } value: {
            if phone.isEmpty {
                Text("profile.contact.no_phone")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
            } else {
                FormattedText(text: phone, format: .phone())
                    .roomieFont(.bodyStrong)
                    .foregroundStyle(Color.roomie.ink)
            }
        }
        .padding(12)
        .background(Color.roomie.sand.opacity(0.6), in: RoomieShapes.medium)
    }

    private var emergency: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("settings.personal_info.emergency_contacts", systemImage: "cross.case")
                .roomieFont(.section)
                .foregroundStyle(emergencyTitle)

            if emergencyContacts.isEmpty {
                Text("profile.contact.no_emergency")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
            }

            // Por posición: los contactos sin guardar comparten id vacío.
            ForEach(Array(emergencyContacts.enumerated()), id: \.offset) { _, contact in
                line {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(contact.name)
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(Color.roomie.ink)

                        Text(contact.relation)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                    }
                } value: {
                    FormattedText(text: contact.phone, format: .phone())
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.ink)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.roomie.leavingRequestBackground, in: RoomieShapes.medium)
        .overlay {
            RoomieShapes.medium.stroke(Color.roomie.leavingRequestBorder, lineWidth: 1)
        }
    }

    /// Etiqueta y valor en una fila, o apilados si no caben.
    private func line<Leading: View, Value: View>(
        @ViewBuilder label: () -> Leading,
        @ViewBuilder value: () -> Value
    ) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                label()
                Spacer(minLength: 0)
                value()
            }
            VStack(alignment: .leading, spacing: 4) {
                label()
                value()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    ProfileContactSection(
        phone: "5512345678",
        emergencyContacts: [EmergencyContact(name: "Luis Ruiz", relation: "Hermano", phone: "5587654321")]
    )
    .padding()
    .bg()
}
