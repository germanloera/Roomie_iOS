//
//  ReviewPaymentBottomSheet.swift
//  TrustedRoomie
//

import SwiftUI

/// El titular valida un pago avisado o lo devuelve a pendiente.
struct ReviewPaymentBottomSheet: View {
    let vm: PaymentsViewModel
    let share: SharedPaymentShare

    var body: some View {
        PaymentSheetContent(
            title: L10n.Payments.reviewTitle(vm.name(of: share)),
            action: "payments.validate",
            isEnabled: true,
            isSubmitting: vm.isSubmitting,
            errorMessage: vm.sheetErrorMessage,
            onClose: vm.closeSheet
        ) {
            Task { await vm.reviewPayment(accept: true) }
        } content: {
            Text(verbatim: "\(vm.payment(of: share)?.name ?? "") · \(share.amount.currencyText(nil))")
                .font(.dmSans(.semiBold, size: 16))
                .foregroundStyle(Color.roomie.ink)

            receipt

            PaymentSheetNote(text: L10n.string("payments.reject_hint"))

            BaseSimpleButton(
                text: "payments.reject",
                textColor: Color.roomie.destructive,
                borderColor: Color.roomie.destructive
            ) {
                Task { await vm.reviewPayment(accept: false) }
            }
        }
    }

    @ViewBuilder
    private var receipt: some View {
        switch vm.reviewedReceipt {
        case .none:
            PaymentSheetNote(text: L10n.string("payments.receipt.none"))
        case .loading:
            loading
        case .failed:
            failed
        case .loaded(let url):
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .frame(maxWidth: .infinity, maxHeight: 360)
                        .accessibilityLabel("payments.receipt")
                } else if phase.error != nil {
                    failed
                } else {
                    loading
                }
            }
            // Al reintentar, la dirección puede ser la misma y AsyncImage no volvería a cargarla.
            .id(vm.receiptRevision)
        }
    }

    private var loading: some View {
        ProgressView()
            .frame(maxWidth: .infinity, minHeight: 120)
    }

    private var failed: some View {
        VStack(spacing: 10) {
            PaymentSheetNote(text: L10n.string("payments.receipt.load_error"))
            BaseSimpleButton(text: "common.retry") {
                Task { await vm.loadReviewedReceipt() }
            }
        }
    }
}

#Preview {
    ReviewPaymentBottomSheet(vm: PaymentsViewModel(), share: SharedPaymentShare(id: "1", amount: 450))
}
