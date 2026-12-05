//
//  Map.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/19/26.
//

import Foundation
import MapKit

struct PlacePin: Identifiable {
    let id: String // Your custom ID
    let title: String
    let coordinate: CLLocationCoordinate2D
}
