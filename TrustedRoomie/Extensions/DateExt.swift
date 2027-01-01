//
//  DateExt.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/23/26.
//

import Foundation
import Observation

extension String {
    /// Convierte una fecha SQL a un formato corto, p. ej. "12 jul". Un `yyyy-MM-dd` conserva su día;
    /// un timestamp usa el día en la zona horaria del usuario.
    /// Devuelve el texto original si no se puede interpretar.
    public var shortSQLDate: String {
        sqlDate(.dateTime.day().month(.abbreviated))
    }

    /// Como `shortSQLDate`, con el año: "12 jul 2026".
    public var longSQLDate: String {
        sqlDate(.dateTime.day().month(.abbreviated).year())
    }

    /// Solo el día: "12". Separado del mes porque su orden cambia con el idioma.
    var sqlDayNumber: String { sqlDate(.dateTime.day()) }

    /// Solo el mes corto: "jul".
    var sqlShortMonth: String { sqlDate(.dateTime.month(.abbreviated)) }

    /// Mes de una renta: "julio", o "julio 2027" si no es de este año.
    var rentMonthName: String {
        hasPrefix(Date.now.sqlDay.prefix(4)) ? sqlDate(.dateTime.month(.wide)) : sqlDate(.dateTime.month(.wide).year())
    }

    private func sqlDate(_ format: Date.FormatStyle) -> String {
        // Se interpreta y se muestra en la misma zona para que un `date` no cambie de día.
        let strategy = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
        guard let date = try? strategy.parse(serverDate?.sqlDay ?? String(prefix(10))) else { return self }

        var style = format
        style.timeZone = .gmt
        return date.formatted(style)
    }
}

nonisolated extension String {
    /// "20:30" con el formato de hora del usuario. Devuelve el texto original si tiene otro formato, como "8:00 pm".
    var shortTime: String {
        let parts = split(separator: ":")
        guard parts.count >= 2, let hour = Int(parts[0]), let minute = Int(parts[1]),
              let date = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) else { return self }
        return date.formatted(date: .omitted, time: .shortened)
    }
}

nonisolated extension String {
    /// Suma meses a un `yyyy-MM-01`.
    func addingMonths(_ count: Int) -> String {
        let parts = split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return self }
        let months = parts[0] * 12 + parts[1] - 1 + count
        return String(format: "%04d-%02d-01", months / 12, months % 12 + 1)
    }
}

nonisolated extension Date {
    /// `yyyy-MM-01` del mes en curso.
    static var thisSQLMonth: String { "\(Date.now.sqlDay.prefix(7))-01" }

    /// `HH:mm` de la hora local, en 24 horas.
    var sqlTime: String {
        String(formatted(Date.ISO8601FormatStyle(timeZone: .current).time(includingFractionalSeconds: false)).prefix(5))
    }

    /// `yyyy-MM-dd` del día en la zona horaria del usuario, no en GMT.
    public var sqlDay: String {
        formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
    }
}

extension Date {
    /// La regla de las fechas de los formularios. Quien la observa la vuelve a comprobar al cambiar el día.
    var isTodayOrLater: Bool {
        _ = DayChange.shared.count
        return sqlDay >= Date.now.sqlDay
    }
}

/// Cuenta los cambios de día con la app abierta.
@Observable
private final class DayChange {
    static let shared = DayChange()
    private(set) var count = 0

    private init() {
        NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { DayChange.shared.count += 1 }
        }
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
