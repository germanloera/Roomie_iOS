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
    public var shortSQLDate: String {
        sqlDate(.dateTime.day().month(.abbreviated))
    }

    /// Como `shortSQLDate`, con el año: "12 jul 2026".
    public var longSQLDate: String {
        sqlDate(.dateTime.day().month(.abbreviated).year())
    }

    private func sqlDate(_ format: Date.FormatStyle) -> String {
        // Se interpreta y se muestra en la misma zona para que un `date` no cambie de día.
        let strategy = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
        guard let date = try? strategy.parse(String(prefix(10))) else { return self }

        var style = format
        style.timeZone = .gmt
        return date.formatted(style)
    }
}

nonisolated extension Date {
    /// `yyyy-MM-dd` del día en la zona horaria del usuario, no en GMT.
    public var sqlDay: String {
        formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
    }
}

nonisolated extension String {
    /// Interpreta un `timestamptz` de Postgres, con o sin fracciones de segundo.
    var serverDate: Date? {
        try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(self)
    }

    /// Hora local de un `timestamptz`, p. ej. "9:15". Vacío si no se puede interpretar.
    var localTime: String {
        serverDate?.formatted(date: .omitted, time: .shortened) ?? ""
    }

    /// Hora si es de hoy; si no, la fecha corta. Vacío si no se puede interpretar.
    var localTimeOrDate: String {
        guard let date = serverDate else { return "" }
        if Calendar.current.isDateInToday(date) { return localTime }
        let isThisYear = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
        let style = Date.FormatStyle.dateTime.day().month(.abbreviated)
        return date.formatted(isThisYear ? style : style.year())
    }
}
