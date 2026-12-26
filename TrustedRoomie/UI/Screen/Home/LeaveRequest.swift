//
//  LeaveRequest.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pantalla para que un inquilino solicite su salida, o el titular proponga la de un inquilino con una fecha.
/// Equivalente en SwiftUI al composable `LeaveRequest` de Jetpack Compose (`ui.screen.home`).
@MainActor
public struct LeaveRequest: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    @Environment(RoomiesViewModel.self) private var vm: RoomiesViewModel?
    @State private var isVisible = false

    public init() {}

    public var body: some View {
        if let vm {
            content(vm: vm)
        }
    }

    private func roleText(_ role: OccupantRoleEnum?) -> String {
        role == .leaseholder ? L10n.string("roomies.chip.titular") : L10n.string("roomies.chip.tenant")
    }

    private func send(_ vm: RoomiesViewModel) {
        Task {
            // Si el usuario ya salió de la pantalla mientras guardaba, no se cierra otra por error.
            if await vm.submitLeave(), isVisible {
                router?.back()
            }
        }
    }

    private func content(vm: RoomiesViewModel) -> some View {
        @Bindable var vm = vm
        let name = vm.selectedRoomie?.displayName ?? ""

        return VStack {
            VStack(alignment: .leading, spacing: 10) {
                // Tarjeta de información del inquilino
                BaseCard {
                    HStack(alignment: .center, spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.roomie.warn)
                                .frame(width: 30, height: 30)

                            Text(name.initials())
                                .font(.dmSans(.semiBold, size: 11.4))
                                .lineSpacing(17.1 - 11.4)
                                .foregroundStyle(Color.roomie.messageText)
                        }
                        .frame(width: 30, height: 30)

                        VStack(alignment: .leading, spacing: 0) {
                            Text(name)
                                .font(.dmSans(.semiBold, size: 14))
                                .lineSpacing(20 - 14)
                                .foregroundStyle(Color.roomie.ink)

                            Text(roleText(vm.selectedRoomie?.role))
                                .font(.dmSans(.regular, size: 12))
                                .lineSpacing(16 - 12)
                                .foregroundStyle(Color.roomie.mute)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Tarjeta de aviso aclaratorio
                VStack(alignment: .leading, spacing: 0) {
                    Text(
                        vm.isTitular ? "roomies.leave_request.titular_notice" : "roomies.invite.notice"
                    )
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.ink.opacity(0.7))
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.roomie.sand)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Etiqueta Razón
                Text("roomies.leave_request.reason_label")
                    .font(.dmSans(.semiBold, size: 12))
                    .lineSpacing(16 - 12)
                    .foregroundStyle(Color.roomie.mute)

                // Chips de selección de motivo (Flow / Wrapping)
                WrappingHStack(horizontalSpacing: 8, verticalSpacing: 8) {
                    ForEach(LeaveReason.allCases) { reason in
                        ToggleChip(
                            isSelected: Binding(
                                get: { vm.leaveReason == reason },
                                set: { if $0 { vm.leaveReason = reason } }
                            ),
                            text: reason.label
                        )
                    }
                }

                if vm.isTitular {
                    FutureDatePicker(label: "roomies.exit.date_label", date: $vm.leaveDate)
                }

                // Campo de comentarios opcionales
                InputWithLabel(
                    label: "roomies.leave_request.comments_label",
                    lines: 3,
                    text: $vm.leaveComment
                )

                // Mensaje informativo inferior
                Text("roomies.leave_request.acceptance_notice")
                    .font(.dmSans(.regular, size: 12))
                    .lineSpacing(16 - 12)
                    .foregroundStyle(Color.roomie.mute)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            LeaveRequestBottomBar(onLeaveTap: { send(vm) })
                .formSubmitState(isEnabled: vm.canSubmitLeave, isSubmitting: vm.isSubmitting)
        }
        .errorAlert($vm.formErrorMessage)
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
    }
}

/// Contenedor de flujo horizontal para envolver elementos (`FlowRow` en Compose).
private struct WrappingHStack<Content: View>: View {
    let horizontalSpacing: CGFloat
    let verticalSpacing: CGFloat
    let content: Content

    init(
        horizontalSpacing: CGFloat = 8,
        verticalSpacing: CGFloat = 8,
        @ViewBuilder content: () -> Content
    ) {
        self.horizontalSpacing = horizontalSpacing
        self.verticalSpacing = verticalSpacing
        self.content = content()
    }

    var body: some View {
        FlowLayout(spacing: horizontalSpacing, lineSpacing: verticalSpacing) {
            content
        }
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }

        return CGSize(width: maxWidth, height: currentY + lineHeight)
    }

    func placeSubviews(
        in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > bounds.maxX && currentX > bounds.minX {
                currentX = bounds.minX
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: .unspecified)
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

#Preview {
    LeaveRequest()
        .environment(NavigationRouter())
        .environment(RoomiesViewModel())
}
