//
//  PublishSharedServices.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección de servicios compartidos para el flujo de publicación de alojamiento.
/// Equivalente en SwiftUI al composable `PublishSharedServices` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishSharedServices: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    @State public var services: [ListingSharedService] = []
    public var onItemsChanged: (([ListingSharedService]) -> Void)?

    public init(
        items: [ListingSharedService],
        onItemsChanged: (([ListingSharedService]) -> Void)? = nil
    ) {
              
        self.services = items
        self.onItemsChanged = onItemsChanged
        
    }


    public var body: some View {
      
            
            PublishAddPaymentSection(
                title: L10n.string("listing.publish.services_title"),
                placeHolder: L10n.string("listing.publish.services_placeholder"),
                items: services,
                onItemsChanged: onItemsChanged
            )
            
    }
}

