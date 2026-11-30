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

    @ViewBuilder
    public func tabMoldifier(config: ScreenConfig, tab: TabEnum, router: NavigationRouter) -> some View {
        
        
        
        switch tab {
            
        case .map:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .safeAreaInset(edge: .top)  {
                    MapTop()
                }
            
           // modifier(TabTitleModifier(config: config, tab: tab))
        case .list:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
        case .chat:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Mensajes")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
        case .notifications:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Notificaciones")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        
                    } label: {
                        Text("notifications.mark_all_read")
                            .font(.dmSans(.semiBold, size: 12))
                            .foregroundStyle(Color.roomie.pine)
                            .multilineTextAlignment(.center)
                    }
                    .buttonStyle(.plain)
                }.hideBackgroundIfAvailable()
            }
        case .profile:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {
                    
                    Button {
                        router.navigate(to: SettingsRoute.Settings())
                    } label: {

                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 40.0, height: 40.0)
                    }
                    .buttonStyle(.plain)
                }
            }
        case .home:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
        case .payments:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
            }
        case .roomies:
            self.navigationBarTitleDisplayMode(.inline)
                .toolbar
            {
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                ToolbarItem(placement: .confirmationAction) {}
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


extension ToolbarContent {
    @ToolbarContentBuilder
    func hideBackgroundIfAvailable() -> some ToolbarContent {
        if #available(iOS 26.0, *) {
            self.sharedBackgroundVisibility(.hidden)
        } else {
            self
        }
    }
}
