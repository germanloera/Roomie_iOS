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

    /// Los contactos sin teléfono no se muestran.
    public init(phone: String?, emergencyContacts: [EmergencyContact]) {
        self.phone = phone.orEmpty
        self.emergencyContacts = emergencyContacts.filter { !$0.phone.isEmpty }
    }

    public var body: some View {
        DashboardSection(
            title: L10n.string("settings.personal_info.contact_title"),
            actionText: L10n.string("common.edit"),
            action: { router?.navigate(to: SettingsRoute.PersonalInfoScreen()) }
        ) {
            phoneRow
            EmergencyContactsCard(contacts: emergencyContacts)
                .padding(.top, 8)
        }
    }

    private var phoneRow: some View {
        FlatRow(
            title: L10n.string("settings.personal_info.phone"),
            leading: { IconCircle(systemName: "phone") },
            detail: {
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
        )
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
