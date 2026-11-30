//
//  ViewExt.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI

extension View {

    public func screenSetup(config: ScreenConfig) -> some View {
        self.title(config: config)
            .screenFrame()
            .bg()
    }

    public func tabMoldifier(config: ScreenConfig, tab: TabEnum) -> some View {
        
        switch tab {
            
        case .map:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .top)  {
                    MapTop()
                }
            
           // modifier(TabTitleModifier(config: config, tab: tab))
        case .list:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
            }
        case .chat:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Mensajes")
                }
            }
        case .notifications:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
            }
        case .profile:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
            }
        case .home:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
            }
        case .payments:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
            }
        case .roomies:
            self.toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
            }
        }
        
        
       
    }

    public func screenFrame() -> some View {
        self.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 20)
    }

    public func title(config: ScreenConfig) -> some View {
        modifier(TitleModifier(config: config))
    }

    public func bg() -> some View {
        modifier(AppBackground())
    }

    /// Aplica el fondo adaptativo de tarjeta (Light/Dark mode) al componente donde se llame.
    public func cardFill(cornerRadius: CGFloat? = nil, hasShadow: Bool = false) -> some View {
        modifier(CardBackground(cornerRadius: cornerRadius, hasShadow: hasShadow))
    }

    /// Alias de `cardFill` para aplicar el fondo adaptativo de tarjeta al componente.
    public func cardBackground(cornerRadius: CGFloat? = nil, hasShadow: Bool = false) -> some View {
        modifier(CardBackground(cornerRadius: cornerRadius, hasShadow: hasShadow))
    }

    /// Aplica un borde punteado/discontinuo con esquinas redondeadas.
    /// Equivalente en SwiftUI a `Modifier.dashedBorder(...)` de Jetpack Compose.
    public func dashedBorder(
        color: Color,
        cornerRadius: CGFloat = 16,
        lineWidth: CGFloat = 1,
        dash: [CGFloat] = [4, 4]
    ) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(style: StrokeStyle(lineWidth: lineWidth, dash: dash))
                .foregroundStyle(color)
        )
    }
}
