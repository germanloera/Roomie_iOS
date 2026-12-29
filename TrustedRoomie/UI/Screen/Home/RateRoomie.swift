//
//  RateRoomie.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pantalla para calificar y dejar una reseña a un inquilino, al titular o al lugar.
/// Equivalente en SwiftUI al composable `RateRoomie` de Jetpack Compose (`ui.screen.home`).
@MainActor
public struct RateRoomie: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    @Environment(RoomiesViewModel.self) private var vm: RoomiesViewModel?
    @State private var isVisible = false

    public init() {}

    public var body: some View {
        if let vm {
            content(vm: vm)
        }
    }

    private func content(vm: RoomiesViewModel) -> some View {
        @Bindable var vm = vm
        let name = vm.reviewTarget?.name ?? ""

        return VStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    RateItem(
                        initial: name.initials(),
                        name: name,
                        role: roleText(vm.reviewTarget?.type),
                        rating: Float(vm.reviewStars),
                        placeholder: "roomies.rate.comment_placeholder",
                        onRatingChanged: { vm.reviewStars = Int($0) },
                        onCommentChanged: { vm.reviewComment = $0 }
                    )

                    Text(
                        "roomies.rate.disclaimer"
                    )
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            BottomCTAButton(
                text: "roomies.rate.submit",
                color: Color.roomie.pineFill
            ) {
                send(vm)
            }
            .formSubmitState(isEnabled: vm.canSubmitReview, isSubmitting: vm.isSubmitting)
        }
        .errorAlert($vm.formErrorMessage)
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
    }

    /// El lugar no tiene rol.
    private func roleText(_ type: ReviewTargetTypeEnum?) -> String {
        switch type {
        case .titular: L10n.string("roomies.chip.titular")
        case .inquilino: L10n.string("roomies.chip.tenant")
        case .lugar, nil: ""
        }
    }

    private func send(_ vm: RoomiesViewModel) {
        Task {
            // Si el usuario ya salió de la pantalla mientras guardaba, no se cierra otra por error.
            if await vm.submitReview(), isVisible {
                router?.back()
            }
        }
    }
}

#Preview {
    RateRoomie()
        .environment(NavigationRouter())
        .environment(RoomiesViewModel())
}
