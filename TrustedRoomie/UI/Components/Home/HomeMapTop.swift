//
//  HomeMapTop.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/30/26.
//

import SwiftUI

public struct MapTop: View {
 
    
    public var body : some View {
        HStack(alignment: .center, spacing: 12) {
            InputWithIcon(
                placeHolder: "explore.search_placeholder",
                iconName: "outline_search_24"
            )
            .padding(.horizontal, 15)
            
        }
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)// O un ancho específico
    }
}
