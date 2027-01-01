//
//  NotifyPaymentBottomSheet.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import PhotosUI
import SwiftUI

/// El inquilino avisa que pagó su parte, con comprobante opcional.
/// Equivalente en SwiftUI al composable `NotifyPaymentBottomSheet` de Jetpack Compose (`ui.components.botttom_sheets`).
struct NotifyPaymentBottomSheet: View {
    let vm: PaymentsViewModel
    let share: SharedPaymentShare

    @State private var isPicking = false
    @State private var selection: PhotosPickerItem?

    var body: some View {
        PaymentSheetContent(
            title: L10n.string("payments.notify_payment"),
            action: "bottomsheet.notify_payment.submit",
            isEnabled: !vm.isLoadingReceipt,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.reportPayment() }
        } content: {
            PaymentSheetSummary(payment: vm.payment(of: share), amount: share.amount) {
                IconCircle(systemName: "creditcard")
            }

            if vm.payment(of: share)?.isRent == true {
                PaymentSheetNote(text: L10n.string("rent.informative"), systemIcon: "info.circle")
            }

            if let receipt = vm.receipt.flatMap(UIImage.init(data:)) {
                Image(uiImage: receipt)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: 180)
                    .accessibilityLabel("payments.receipt")

                BaseSimpleButton(text: "payments.receipt.remove", iconName: "trash_icon", onTap: vm.removeReceipt)
            } else {
                attachButton
            }
        }
        .photosPicker(isPresented: $isPicking, selection: $selection, matching: .images)
        .onChange(of: selection) { _, item in
            guard let item else { return }
            selection = nil
            Task { await vm.pickReceipt(item) }
        }
    }

    private var attachButton: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: 12) {
                Image("clip_icon")
                    .renderingMode(.original)

                VStack(alignment: .leading, spacing: 0) {
                    Text("bottomsheet.notify_payment.attach_receipt")
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.ink)

                    Text("bottomsheet.notify_payment.attach_hint")
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }

                Spacer()
            }
            .padding(16)
            .background(Color.roomie.cardGlass)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .dashedBorder(color: Color.roomie.mute, cornerRadius: 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .formSubmitState(isEnabled: !vm.isLoadingReceipt, isSubmitting: vm.isLoadingReceipt)
    }
}

#Preview {
    NotifyPaymentBottomSheet(vm: PaymentsViewModel(), share: SharedPaymentShare(id: "1", amount: 450))
}
