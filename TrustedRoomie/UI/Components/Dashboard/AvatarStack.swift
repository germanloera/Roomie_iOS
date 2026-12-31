import SwiftUI

/// Los primeros tres avatares, encimados. Es decorativo: el total va en el texto de al lado.
struct AvatarStack: View {
    let names: [String]

    var body: some View {
        HStack(spacing: -8) {
            ForEach(Array(names.prefix(3).enumerated()), id: \.offset) { _, name in
                InitialsAvatar(initials: name.initials(), size: 32)
                    .overlay { Circle().strokeBorder(Color.roomie.paper, lineWidth: 2) }
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    AvatarStack(names: ["Ana", "Luis", "Mariana", "Diego"])
        .padding()
        .bg()
}
