//
//  FlatList.swift
//  TrustedRoomie
//
//  Piezas compartidas por Inicio, Pagos, Agenda y Roomies.
//

import SwiftUI

extension View {
    /// Fila de una lista plana: sin tarjeta y con un divisor debajo.
    func flatRow() -> some View {
        padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.roomie.line).frame(height: 1)
            }
    }
}

/// Pestañas de sección subrayadas, con contador opcional.
struct UnderlineTabs<Tab: Hashable & Identifiable>: View {
    let tabs: [Tab]
    @Binding var selection: Tab
    let label: (Tab) -> String
    let count: (Tab) -> Int

    var body: some View {
        HStack(spacing: 24) {
            ForEach(tabs) { tab in
                let isSelected = tab == selection
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selection = tab }
                } label: {
                    HStack(spacing: 6) {
                        Text(label(tab))
                            .roomieFont(.bodyStrong)
                            .foregroundStyle(isSelected ? Color.roomie.ink : Color.roomie.mute)

                        if count(tab) > 0 {
                            Text(count(tab), format: .number)
                                .roomieFont(.captionStrong)
                                .foregroundStyle(isSelected ? Color.roomie.onPineContainer : Color.roomie.mute)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 1)
                                .background(isSelected ? Color.roomie.pineContainer : Color.roomie.sand, in: .capsule)
                        }
                    }
                    .frame(minHeight: 44)
                    .overlay(alignment: .bottom) {
                        if isSelected {
                            Capsule().fill(Color.roomie.pine).frame(height: 2)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.roomie.line).frame(height: 1)
        }
    }
}

/// Resumen de los gastos de la casa desde el punto de vista del usuario.
/// Filtros de una lista, en una sola línea.
struct FilterChips<Filter: Hashable>: View {
    let filters: [Filter]
    @Binding var selection: Filter
    let label: (Filter) -> LocalizedStringKey

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
                ForEach(filters, id: \.self) { filter in
                    let isSelected = filter == selection
                    Button { selection = filter } label: {
                        Text(label(filter))
                            .roomieFont(.captionStrong)
                            .foregroundStyle(isSelected ? Color.roomie.onPineContainer : Color.roomie.mute)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isSelected ? Color.roomie.pineContainer : .clear, in: .capsule)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

/// Sección sin tarjeta: divisor, título y contenido.
struct FlatSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle().fill(Color.roomie.line).frame(height: 1)
            Text(title)
                .roomieFont(.heading)
                .foregroundStyle(Color.roomie.ink)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

struct PaymentSummary {
    let isTitular: Bool
    /// Lo que el titular ya cobró este mes, o lo que el inquilino aún debe.
    var amount = 0.0
    /// Lo que el inquilino avisó y el titular aún no valida.
    var inReview = 0.0
    /// Partes de los gastos que vencen este mes: las de los inquilinos para el titular, las propias para el inquilino.
    var validated = 0
    var total = 0
    /// Avisos que el titular tiene por revisar.
    var toConfirm = 0

    init(payments: [SharedPayment], shares: [SharedPaymentShare], userId: String?, isTitular: Bool) {
        self.isTitular = isTitular
        guard let userId = userId?.lowercased() else { return }
        // La parte del titular no es un cobro.
        let relevant = shares.filter { ($0.userId.lowercased() == userId) != isTitular }
        let month = Date.now.sqlDay.prefix(7)
        let dueThisMonth = Set(payments.filter { $0.dueDate.hasPrefix(month) }.map(\.id))
        let monthly = relevant.filter { dueThisMonth.contains($0.sharedPaymentId) }
        total = monthly.count
        validated = monthly.count { $0.status == .validado }

        if isTitular {
            amount = Self.sum(relevant.filter { share in
                guard share.status == .validado, let date = share.titularConfirmedAt?.serverDate else { return false }
                return Calendar.current.isDate(date, equalTo: .now, toGranularity: .month)
            })
            toConfirm = relevant.count { $0.status == .faltaTitular }
        } else {
            amount = Self.sum(relevant.filter { $0.status == .pendiente || $0.status == .faltaInquilino })
            inReview = Self.sum(relevant.filter { $0.status == .faltaTitular })
        }
    }

    /// Se redondea a centavos: una suma de `Double` puede dar 99.99999.
    private static func sum(_ shares: [SharedPaymentShare]) -> Double {
        (shares.reduce(0) { $0 + $1.amount } * 100).rounded() / 100
    }
}

/// Importe grande con barra de avance, directamente sobre el fondo.
struct PaymentSummaryView: View {
    let summary: PaymentSummary
    var currency: String?
    /// Con acción muestra el botón que lleva a Pagos.
    var onReview: (() -> Void)?

    private var isUpToDate: Bool { !summary.isTitular && summary.amount == 0 }

    private var actionLabel: LocalizedStringKey {
        if summary.isTitular { return summary.toConfirm > 0 ? "payments.review" : "home.summary.view_payments" }
        return isUpToDate ? "home.summary.view_payments" : "home.summary.pay"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(summary.isTitular ? "home.overview.collected_this_month" : "home.summary.pending")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)

                Group {
                    if isUpToDate {
                        Text("home.summary.up_to_date")
                    } else {
                        Text(summary.amount.currencyText(currency))
                    }
                }
                .roomieFont(.display)
                .foregroundStyle(Color.roomie.ink)

                if summary.inReview > 0 {
                    Text(L10n.Home.inReview(summary.inReview.currencyText(currency)))
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                }
            }

            if summary.total > 0 {
                ProgressView(value: Double(summary.validated), total: Double(summary.total))
                    .tint(Color.roomie.pine)
                    .accessibilityHidden(true)
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    if summary.total > 0 {
                        Text(L10n.Home.validatedShares(summary.validated, of: summary.total))
                            .foregroundStyle(Color.roomie.mute)
                    }
                    if summary.toConfirm > 0 {
                        Text(L10n.Home.pendingConfirmations(summary.toConfirm))
                            .foregroundStyle(Color.roomie.ink)
                    }
                }
                .roomieFont(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)

                if let onReview {
                    Button(action: onReview) {
                        Text(actionLabel)
                            .roomieFont(.captionStrong)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(Color.roomie.pineFill, in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 16)
    }
}

#Preview {
    @Previewable @State var section = PaymentsDestination.services
    VStack(spacing: 0) {
        UnderlineTabs(tabs: PaymentsDestination.allCases, selection: $section, label: \.label) { $0.rawValue }
        PaymentSummaryView(
            summary: PaymentSummary(
                payments: [SharedPayment(id: "1", dueDate: Date.now.sqlDay)],
                shares: [SharedPaymentShare(id: "1", sharedPaymentId: "1", userId: "a", amount: 5800, status: .pendiente)],
                userId: "a",
                isTitular: false
            )
        ) {}
        Text(verbatim: "Fila").flatRow()
    }
    .padding()
    .bg()
}
