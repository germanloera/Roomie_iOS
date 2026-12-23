//
//  DateOnlyFormat.swift
//  TrustedRoomie
//

import Foundation

/// Formato para columnas `date` de Postgres ("2025-03-14"), que no llevan hora ni zona horaria.
/// Se leen y se muestran en GMT para que la zona del dispositivo no cambie el día ni el mes.
public enum DateOnlyFormat {
    /// "2025-03-14" -> "mar 2025". Cadena vacía si la fecha falta o no es válida.
    public static func monthYear(
        _ value: String?,
        locale: Locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "es")
    ) -> String {
        guard let value, let date = formatter("yyyy-MM-dd", Locale(identifier: "en_US_POSIX")).date(from: value) else {
            return ""
        }
        return formatter("MMM yyyy", locale).string(from: date)
    }

    private static func formatter(_ format: String, _ locale: Locale) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.locale = locale
        formatter.dateFormat = format
        return formatter
    }
}
