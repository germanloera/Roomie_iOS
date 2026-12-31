import SwiftUI

/// Cómo va alguien con sus pagos. El texto dice el estado: el color solo lo refuerza.
struct BalanceChip: View {
    let status: BalanceStatus

    var body: some View {
        switch status {
        case .overdue:
            Chip(
                text: "home.balances.overdue",
                color: Color.roomie.emergencyContainer,
                textColor: Color.roomie.emergencyText
            )
        case .inReview: YellowChip(text: "home.balances.to_validate")
        case .pending: Chip(text: "common.pending", color: Color.roomie.sand, textColor: Color.roomie.ink)
        case .upToDate: GreenChip(text: "home.balances.up_to_date")
        }
    }
}
