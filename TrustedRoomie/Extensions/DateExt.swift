//
//  DateExt.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/23/26.
//

import Foundation

extension String {
    /// Convierte una fecha SQL (`yyyy-MM-dd` o un timestamp que empiece así) a un formato corto, p. ej. "12 jul".
    /// Devuelve el texto original si no se puede interpretar.
    var shortSQLDate: String {
        // Se interpreta y se muestra en la misma zona para que un `date` no cambie de día.
        let strategy = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
        guard let date = try? strategy.parse(String(prefix(10))) else { return self }

        var style = Date.FormatStyle.dateTime.day().month(.abbreviated)
        style.timeZone = .gmt
        return date.formatted(style)
    }
}
