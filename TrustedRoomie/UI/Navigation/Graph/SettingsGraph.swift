//
//  SettingsGraph.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

public enum SettingsRoute: Hashable, Identifiable {

    case Settings(title: String = L10n.string("settings.preferences.screen_title"))
    case PersonalInfoScreen(title: String = L10n.string("settings.personal_info.title"))
    case NotificationsScreen(title: String = L10n.string("settings.notifications.title"))
    case PrivacyScreen(title: String = L10n.string("settings.privacy.title"))
    case ChangePasswordScreen(title: String = L10n.string("settings.change_password.title"))
    
    public var id: String {
        switch self {
        case .Settings:
            return "Settings"
        case .PersonalInfoScreen:
            return "PersonalInfoScreen"
        case .NotificationsScreen:
            return "NotificationsScreen"
        case .PrivacyScreen:
            return "PrivacyScreen"
        case .ChangePasswordScreen:
            return "ChangePasswordScreen"
    
        }
    }

}

extension View {
    
    func SettingsGraph() -> some View {
    
        navigationDestination(for: SettingsRoute.self){ route in
            switch route {
            case .Settings(let title) : SettingsScreen(title: title)//
            case .PersonalInfoScreen(let title): PersonalInfoScreen(title: title)
            case .NotificationsScreen(let title): NotificationsScreen().screenSetup(config: ScreenConfig(title: title))
            case .PrivacyScreen(let title): PrivacyScreen().screenSetup(config: ScreenConfig(title: title))
            case .ChangePasswordScreen(let title): ChangePasswordScreen() .screenSetup(config: ScreenConfig(title: title) )
                
            }
    
        }
        
    }
    
    
}
