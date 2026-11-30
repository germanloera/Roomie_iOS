//
//  IconButton.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/28/26.
//

import SwiftUI

public struct TopBarButton: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    var iconName = ""
    var onTap: (() -> Void)?
    
    init(iconName: String = "", onTap: (() -> Void)? = nil) {
        self.iconName = iconName
        self.onTap = onTap
    }
    
    
    public var body: some View {
        
        Button {
            if let tap = onTap{
                tap()
            }
            
        } label: {
            ZStack {
                Circle()
                    .fill(Color.roomie.inputBackground)
                    .frame(width: 40, height: 40)
                    .overlay(
                        Circle()
                            .stroke(Color.roomie.inputBorder, lineWidth: 1)
                    )
                
                Image(systemName: iconName)
                    .renderingMode(.template)
                    .foregroundStyle(Color.roomie.ink)
                    .frame(width: 20, height: 20)
            }
            .frame(width: 40, height: 40)
            
            
        }
    }
}
