import SwiftUI

public enum TabEnum {
    case map
    case list
    case chat
    case notifications
    case profile
    case home
    case payments
    case roomies

}

struct TabTitleModifier: ViewModifier {
    
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var config: ScreenConfig = ScreenConfig()
    public var tab: TabEnum = .map

    init(config: ScreenConfig = ScreenConfig(), tab: TabEnum = .map) {
        self.config = config
        self.tab = tab
    }

    func body(content: Content) -> some View {

        content.navigationBarBackButtonHidden(false)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top)  {
         
                     
                     switch tab {
                     case .map: MapTop()
                     case .list: MapTop()
                     case .chat: ChatTitle()
                     case .notifications: NotificationsTitle()
                     case .profile: ProfileTitle()
                     case .home: MapTop()
                     case .payments: MapTop()
                     case .roomies: MapTop()
                     }
                     
                 
                
            }
    }

    func MapTop() -> some View {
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

    func ChatTitle() -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("chats.title")
                    .font(.fraunces(.regular, size: 24))
                    .lineSpacing(30 - 24)
                    .foregroundStyle(Color.roomie.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .padding(.horizontal, 20)

        }
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }
    
    
    func NotificationsTitle() -> some View {
        VStack(alignment: .leading, spacing: 4) {
        HStack(alignment: .center) {
            Text("navigation.tab.notifications")
                .font(.fraunces(.regular, size: 24))
                .lineSpacing(30 - 24)
                .foregroundStyle(Color.roomie.ink)

            Spacer()

            Button {
                
            } label: {
                Text("notifications.mark_all_read")
                    .font(.dmSans(.semiBold, size: 12))

                    .foregroundStyle(Color.roomie.pine)
                    .multilineTextAlignment(.center)
            }
            .buttonStyle(.plain)
            
            
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
            
            /*
            Text("notifications.registered_disclaimer")
                .font(.dmSans(.regular, size: 12))
                .foregroundStyle(Color.roomie.mute)
                .fixedSize(horizontal: false, vertical: true)
            */
      
        }
        .padding(.bottom, 10)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    
    }
    
    
    
    
    
    func ProfileTitle() -> some View{
        HStack(alignment: .center, spacing: 12) {
        
            Text("navigation.tab.profile")
                .font(.fraunces(.regular, size: 24))
                .lineSpacing(30 - 24)
                .foregroundStyle(Color.roomie.ink)

            Spacer()

            Button {
                router?.navigate(to: SettingsRoute.Settings())
            } label: {

                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 40.0, height: 40.0)
                    .glassEffect()
            }
            .buttonStyle(.plain)
        
        
        
        }
        .padding(.bottom, 10)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }
    

}
