//
//  RateRoomie.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pantalla para calificar y dejar una reseña a un roomie o inquilino.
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
        let name = vm.selectedRoomie?.displayName ?? ""

        return VStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    RateItem(
                        initial: name.initials(),
                        name: name,
                        role: L10n.string(vm.selectedRoomie?.role == .leaseholder ? "roomies.chip.titular" : "roomies.chip.tenant"),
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
