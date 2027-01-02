//
//  EmergencyContactsCard.swift
//  TrustedRoomie
//

import SwiftUI

/// Contactos de emergencia de una persona. Con `onCall`, cada uno es un botón que recibe su teléfono.
struct EmergencyContactsCard: View {
    let contacts: [EmergencyContact]
    var onCall: ((String) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("settings.personal_info.emergency_contacts", systemImage: "cross.case")
                .roomieFont(.section)
                .foregroundStyle(Color.roomie.pine)

            if contacts.isEmpty {
                Text("profile.contact.no_emergency")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
            }

            // Por posición: los contactos sin guardar comparten id vacío.
            ForEach(Array(contacts.enumerated()), id: \.offset) { _, contact in
                if let onCall {
                    Button { onCall(contact.phone) } label: {
                        line(contact)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("roomies.contacts.call")
                } else {
                    line(contact)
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

    /// Persona y teléfono en una fila, o apilados si no caben.
    private func line(_ contact: EmergencyContact) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                person(contact)
                Spacer(minLength: 0)
                phone(contact)
            }
            VStack(alignment: .leading, spacing: 4) {
                person(contact)
                phone(contact)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func person(_ contact: EmergencyContact) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(contact.name)
                .roomieFont(.bodyStrong)
                .foregroundStyle(Color.roomie.ink)

            Text(contact.relation)
                .roomieFont(.caption)
                .foregroundStyle(Color.roomie.mute)
        }
    }

    private func phone(_ contact: EmergencyContact) -> some View {
        FormattedText(text: contact.phone, format: .phone())
            .roomieFont(.body)
            .foregroundStyle(onCall == nil ? Color.roomie.ink : Color.roomie.pine)
    }
}

#Preview {
    let contacts = [EmergencyContact(name: "Luis Ruiz", relation: "Hermano", phone: "5587654321")]
    VStack {
        EmergencyContactsCard(contacts: contacts)
        EmergencyContactsCard(contacts: contacts) { _ in }
    }
    .padding()
    .bg()
}
