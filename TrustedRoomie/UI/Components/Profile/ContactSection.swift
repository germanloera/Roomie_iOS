//
//  ContactSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Sección de contacto del perfil de usuario con número de teléfono y contactos de emergencia.
/// Equivalente en SwiftUI al composable `ProfileContactSection` de Jetpack Compose (`ui.components.profile`).
public struct ProfileContactSection: View {
   
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var vm = ProfileViewModel()

    public var body: some View {
        
        if vm.user.phone == nil {
         EmptyView()
        } else{
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("settings.personal_info.contact_title")
                        .roomieFont(.section)
                        .foregroundStyle(Color.roomie.mute)
                    
                    BaseCard {
                        
                        VStack(alignment: .leading, spacing: 10) {
                            
                            
                            HStack(spacing: 12) {
                                Image("ic_profile")
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 18, height: 18)
                                    .foregroundStyle(Color.roomie.pine)
                                
                                Text("settings.personal_info.phone")
                                    .roomieFont(.body)
                                    .foregroundStyle(Color.roomie.mute)
                                
                                Spacer()
                                
                                FormattedText(text: vm.user.phone, format: .phone())
                                    .roomieFont(.bodyStrong)
                                    .foregroundStyle(Color.roomie.ink)
                            }
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            
                            
                            Rectangle()
                                .fill(Color.roomie.line)
                                .frame(maxWidth: .infinity)
                                .frame(height: 1)
                            
                        }
                        
                        if vm.contact1.phone != "" {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("settings.personal_info.emergency_contacts")
                                    .roomieFont(.captionStrong)
                                    .foregroundStyle(Color.roomie.emergencyText)
                                
                                HStack(spacing: 6) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(vm.contact1.name)
                                            .roomieFont(.bodyStrong)
                                            .foregroundStyle(Color.roomie.ink)

                                        Text(vm.contact1.relation)
                                            .roomieFont(.caption)
                                            .foregroundStyle(Color.roomie.mute)
                                    }

                                    Spacer()

                                    FormattedText(text: vm.contact1.phone, format: .phone())
                                        .roomieFont(.bodyStrong)
                                        .foregroundStyle(Color.roomie.ink)
                                        .fixedSize()
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.roomie.emergencyContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            
                        }
                        
                        if vm.contact2.phone != "" {
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("settings.personal_info.emergency_contacts")
                                    .roomieFont(.captionStrong)
                                    .foregroundStyle(Color.roomie.emergencyText)
                                
                                HStack(spacing: 6) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(vm.contact2.name)
                                            .roomieFont(.bodyStrong)
                                            .foregroundStyle(Color.roomie.ink)

                                        Text(vm.contact2.relation)
                                            .roomieFont(.caption)
                                            .foregroundStyle(Color.roomie.mute)
                                    }

                                    Spacer()

                                    FormattedText(text: vm.contact2.phone, format: .phone())
                                        .roomieFont(.bodyStrong)
                                        .foregroundStyle(Color.roomie.ink)
                                        .fixedSize()
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.roomie.emergencyContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 10)
                .shimmer(active: vm.isLoading)
            }
    }
}

public typealias ContactSection = ProfileContactSection

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 16) {
            ProfileContactSection()
        }
        .padding()
    }
}
