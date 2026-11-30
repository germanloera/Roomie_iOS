//
//  TopBarCenterItem.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/30/26.
//

import SwiftUI

public struct TopBarCenter: View {
    
    private var title: String? = nil
    private var subTitle: String? = nil
    
    init(title: String? = nil, subTitle: String? = nil) {
        self.title = title
        self.subTitle = subTitle
    }
    
    
    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            
            VStack(alignment: .center, spacing: 0) {
                if let _title = self.title {
                    
                    Text(_title)
                        .frauncesFont(.semiBold ,size: 24)
                        .foregroundStyle(Color.roomie.ink)
                }
                if let _sub = self.subTitle{
                    Text(_sub)
                        .dmSansFont(size: 12)
                        .foregroundStyle(Color.roomie.mute)
                }
            }
            .padding(0)
            .frame( alignment: .topLeading)
            
        }
    }
    
}
