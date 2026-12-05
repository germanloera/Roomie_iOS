//
//  NumberExt.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/5/26.
//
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
