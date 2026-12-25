//
//  NumberExt.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/5/26.
//
import Foundation

extension Double {
    /// Monto con su símbolo de moneda; sin decimales si es entero. Usa MXN si no se indica la moneda.
    func currencyText(_ currency: String?) -> String {
        let code = currency ?? ""
        return formatted(
            .currency(code: code.isEmpty ? "MXN" : code)
            .presentation(.narrow)
            .precision(.fractionLength(self == rounded() ? 0 : 2))
        )
    }
}

extension Optional where Wrapped == Double {
    
    var orZero: Double{
        get {
            return self ?? 0.0
        }
        set {
            self = newValue
        }
    }

}


extension Optional where Wrapped == Int {
    
    var orZero: Int{
        get {
            return self ?? 0
        }
        set {
            self = newValue
        }
    }

}

extension Double {
    /// Valor para llenar un campo de monto: sin ceros de más, y vacío si es 0.
    var inputText: String {
        self == 0 ? "" : formatted(.number.grouping(.never).precision(.fractionLength(0...2)).locale(Locale(identifier: "en_US_POSIX")))
    }
}
