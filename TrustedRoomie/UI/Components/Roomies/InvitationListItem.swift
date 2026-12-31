import SwiftUI

/// Una invitación enviada: a quién, para cuándo y qué respondió.
struct InvitationListItem: View {
    let invitation: Invitation
    var onTap: (() -> Void)?

    private var isAccepted: Bool { invitation.status == .aceptada }

    var body: some View {
        let name = invitation.users?.displayName ?? ""
        RoomieListItem(
            initial: name.initials(),
            name: name,
            sinceDate: L10n.Home.moveIn(invitation.proposedMoveInDate.shortSQLDate),
            chipText: invitation.status.label,
            // Los de `GreenChip` si está aceptada.
            chipColor: isAccepted ? Color.roomie.chipGreen : Color.roomie.sand,
            chipTextColor: isAccepted ? Color.roomie.chipGreenText : Color.roomie.ink,
            onTap: onTap
        )
    }
}

#Preview {
    VStack(spacing: 0) {
        ForEach(InvitationStatusEnum.allCases, id: \.self) { status in
            InvitationListItem(
                invitation: Invitation(proposedMoveInDate: "2027-01-15", status: status, users: User(name: "Luis"))
            ) {}
        }
    }
    .padding()
    .bg()
}
