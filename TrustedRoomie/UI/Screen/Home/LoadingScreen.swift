//
//  LoadingScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 12/8/26.
//

import SwiftUI

@MainActor
public struct LoadingScreen: View {
    
    public var body: some View {
        VStack(spacing: 16) {
            Spacer()
            RoomieLottieView("roomie-splash")
                .frame(width: 120, height: 120)
            Spacer()
        }.screenFrame().bg()

    }
    
}
