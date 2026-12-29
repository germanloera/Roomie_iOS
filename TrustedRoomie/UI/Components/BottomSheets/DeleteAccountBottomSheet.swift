//
//  DeleteAccountBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// Confirmación para eliminar la cuenta. Sigue abierta mientras se elimina y muestra el error si falla.
struct DeleteAccountBottomSheetContent: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter
    let vm: OnboardingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("settings.delete_account")
                .roomieFont(.heading)
                .foregroundStyle(Color.roomie.ink)

            Text("settings.delete_account.warning")
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.ink)
                .fixedSize(horizontal: false, vertical: true)

            FormErrorText(message: vm.errorMessage)

            HStack(spacing: 12) {
                BaseSimpleButton(text: "common.cancel", onTap: router.dismissBottomSheet)
                    .formSubmitState(isEnabled: !vm.isLoading, isSubmitting: false)

                BaseSimpleButton(
                    text: "settings.delete_account",
                    textColor: Color.roomie.destructive,
                    borderColor: Color.roomie.destructive,
                    background: Color.roomie.destructiveContainer
                ) {
                    vm.deleteAccount(router: router)
                }
                .formSubmitState(isEnabled: !vm.isLoading, isSubmitting: vm.isLoading)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    DeleteAccountBottomSheetContent(vm: OnboardingViewModel())
        .environment(NavigationRouter())
}
