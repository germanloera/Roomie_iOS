import SwiftUI

/// Avatar circular con iniciales. El nombre siempre va al lado, así que VoiceOver lo omite.
struct InitialsAvatar: View {
    let initials: String
    var size: CGFloat = 30

    var body: some View {
        Text(initials)
            // Tamaño fijo: las iniciales no deben salirse del círculo con texto grande.
            .font(.custom(AppFont.DMSans.semiBold.name, fixedSize: size * 0.38))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color.roomie.clayFill, in: Circle())
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        InitialsAvatar(initials: "MR")
        InitialsAvatar(initials: "MR", size: 72)
    }
}
