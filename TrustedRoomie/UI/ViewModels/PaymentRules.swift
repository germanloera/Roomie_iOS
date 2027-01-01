//
//  PaymentRules.swift
//  TrustedRoomie
//
//  Reglas de importes y estados que comparten Inicio y Pagos.
//

import Foundation

/// Cómo va alguien con los gastos de la casa, de lo más urgente a lo menos.
enum BalanceStatus: CaseIterable {
    case overdue, inReview, pending, upToDate
}

/// Lo validado este mes y todo lo que falta validar, también lo que ya se reportó. En centavos enteros.
struct PaymentProgress {
    fileprivate let paidCents: Double
    fileprivate let pendingCents: Double

    var paid: Double { paidCents / 100 }
    var pending: Double { pendingCents / 100 }
    var total: Double { (paidCents + pendingCents) / 100 }

    /// Parte validada del total, de 0 a 100 y sin redondear hacia arriba.
    var percent: Int {
        let total = paidCents + pendingCents
        return total > 0 ? Int(paidCents * 100 / total) : 0
    }
}

extension SharedPayment {
    /// Lo que vence hoy aún no está vencido.
    var isPastDue: Bool { dueDate < Date.now.sqlDay }

    var isRent: Bool { rentMonth != nil }

    /// El servidor guarda el nombre de la renta en español; aquí se arma en el idioma del usuario.
    var displayName: String {
        guard let month = rentMonth?.rentMonthName else { return name }
        return rentAdjustment == true ? L10n.Payments.rentAdjustment(month) : L10n.Payments.rent(month)
    }

    /// Un mes adelantado solo lleva las partes de quienes lo adelantaron, no el total de la casa.
    func total(with shares: [SharedPaymentShare]) -> Double {
        guard isRent, rentIssued != true else { return totalAmount }
        return shares.filter { $0.sharedPaymentId == id }.cents / 100
    }
}

extension SharedPaymentShare {
    /// Falta que la pague o la reporte quien la debe.
    var isUnpaid: Bool { status == .pendiente || status == .faltaInquilino }

    var isExempt: Bool { exemptedAt != nil }

    /// La base guarda los ids en minúsculas y Auth los entrega en mayúsculas.
    func belongs(to userId: String?) -> Bool { self.userId.lowercased() == userId?.lowercased() }
}

extension [SharedPaymentShare] {
    /// Las partes propias para el inquilino; las de los demás para el titular, cuya parte no es un cobro.
    func relevant(to userId: String?, isTitular: Bool) -> [SharedPaymentShare] {
        filter { $0.belongs(to: userId) != isTitular }
    }

    var progress: PaymentProgress {
        PaymentProgress(
            paidCents: filter { share in
                // Lo exento está liquidado, pero nadie lo pagó.
                guard share.status == .validado, !share.isExempt, let date = share.titularConfirmedAt?.serverDate else { return false }
                return Calendar.current.isDate(date, equalTo: .now, toGranularity: .month)
            }.cents,
            pendingCents: filter { $0.status != .validado }.cents
        )
    }

    /// Situación de estas partes. `pastDue` son los ids de los gastos vencidos.
    func balanceStatus(pastDue: Set<String>) -> BalanceStatus {
        if contains(where: { $0.isUnpaid && pastDue.contains($0.sharedPaymentId) }) { return .overdue }
        if contains(where: { $0.status == .faltaTitular }) { return .inReview }
        return contains(where: \.isUnpaid) ? .pending : .upToDate
    }

    /// En centavos enteros: una suma de `Double` puede dar 99.99999.
    var cents: Double { (reduce(0) { $0 + $1.amount } * 100).rounded() }
}
