//
//  TitleModifier.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/19/26.
//

import SwiftUI

public struct ScreenConfig {
    public var title : String? = nil
    public var subtitle : String? = nil
    public var hideBackButton = false
    public var rightContent :  any View? = nil
    
    public init(
         title: String? = nil,
         subtitle: String? = nil,
         hideBackButton: Bool = false,
         rightContent: AnyView? = nil
     ) {
         self.title = title
         self.subtitle = subtitle
         self.hideBackButton = hideBackButton
         self.rightContent = rightContent
     }
    
}


struct TitleModifier: ViewModifier {

    
    public var config : ScreenConfig = ScreenConfig()
    
    init(config: ScreenConfig = ScreenConfig()) {
        self.config = config
    }
    
    func body(content: Content) -> some View {
        content.navigationBarBackButtonHidden(config.hideBackButton )
            .toolbarVisibility(.visible, for:.navigationBar)
            .toolbar {
                
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: config.title, subTitle: config.subtitle)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                   
                }
                
            }
    }
    
    
    
    func SettingsSaveButton() -> some View {
        HStack(alignment: .center, spacing: 12) {
           
            Button{
                
            }label: {
                
                Text("common.save")
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.ink)
            }

        }
    }
    
    
    
    
    
    
}

