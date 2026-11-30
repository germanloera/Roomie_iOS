//
//  PersonalInfoScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Pantalla para visualizar y editar datos personales e información de contacto del usuario.
/// Equivalente en SwiftUI al composable `PersonalInfoScreen` de Jetpack Compose (`ui.screen.settings`).
@MainActor
public struct PersonalInfoScreen: View {
    
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var viewmodel = ProfileViewModel()
    private var title = ""
    public var onBackTap: (() -> Void)?
    
    public init(title: String, onBackTap: (() -> Void)? = nil) {
        self.onBackTap = onBackTap
        self.title = title
    }
    
    public var body: some View {
        @Bindable var vm = viewmodel
        VStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 13) {
                    
                    Group{
                        InputWithLabel(
                            label: "settings.personal_info.first_name",
                            placeHolder: "",
                            text: $vm.user.name,
                            onTextChanged: { text in
                                viewmodel.setName(text)
                            }
                            
                        )
                        
                        InputWithLabel(
                            label: "settings.personal_info.nickname",
                            placeHolder: "",
                            text: $vm.user.nickname.orEmpty,
                            onTextChanged: { text in
                                viewmodel.setNickname(text)
                            }
                        )
                        
                        InputWithLabel(
                            label: "auth.login.email_label",
                            placeHolder: "",
                            text: $vm.user.email,
                            onTextChanged: { text in
                                viewmodel.setEmail(text)
                            }
                        )
                        
                        InputWithLabel(
                            label: "settings.personal_info.phone",
                            placeHolder: "",
                            text: $vm.user.phone.orEmpty,
                            format: .phone(),
                            restrictions: [
                                .minLength(min: 10, message: "Debe incluir los 10 dígitos"),
                            ],
                            onTextChanged: { text in
                                viewmodel.setPhone(text)
                            }
                        )
                        
                    }
                        
                    BaseListingCardSection(label: "settings.personal_info.emergency_contacts") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("settings.personal_info.emergency_disclaimer")
                                .font(.dmSans(.regular, size: 12))
                                .lineSpacing(16 - 12)
                                .foregroundStyle(Color.roomie.emergencyText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            BaseListingCardSection(label: "settings.personal_info.contact_1") {
                                VStack(alignment: .leading, spacing: 10) {
                                    InputWithLabel(
                                        label: "settings.personal_info.first_name",
                                        placeHolder: "",
                                        text: $vm.contact1.name ,
                                        onTextChanged: { t in
                                            vm.contact1.name = t
                                            vm.updateEmergencyContacts(contact1: vm.contact1, contact2: vm.contact2)
                                        }
                                    )
                                    
                                    InputWithLabel(
                                        label: "settings.personal_info.relationship",
                                        placeHolder: "",
                                        text: $vm.contact1.relation,
                                        onTextChanged: { t in
                                            vm.contact1.relation = t
                                            vm.updateEmergencyContacts(contact1: vm.contact1, contact2: vm.contact2)
                                        }
                                    )
                                    
                                    InputWithLabel(
                                        label: "settings.personal_info.phone",
                                        placeHolder: "",
                                        text: $vm.contact1.phone,
                                        format: .phone(),
                                        restrictions: [
                                            .minLength(min: 10, message: "Debe incluir los 10 dígitos")
                                        ],
                                        onTextChanged: { t in
                                            vm.contact1.phone = t
                                            vm.updateEmergencyContacts(contact1: vm.contact1, contact2: vm.contact2)
                                        }
                                    )
                                }
                            }
                            BaseListingCardSection(label: "settings.personal_info.contact_2") {
                                VStack(alignment: .leading, spacing: 10) {
                                    InputWithLabel(
                                        label: "settings.personal_info.first_name",
                                        placeHolder: "",
                                        text: $vm.contact2.name,
                                        onTextChanged: { t in
                                            vm.contact2.name = t
                                            vm.updateEmergencyContacts(contact1: vm.contact1, contact2: vm.contact2)
                                        }
                                    )
                                    
                                    InputWithLabel(
                                        label: "settings.personal_info.relationship",
                                        placeHolder: "",
                                        text: $vm.contact2.relation,
                                        onTextChanged: { t in
                                            vm.contact2.relation = t
                                            vm.updateEmergencyContacts(contact1: vm.contact1, contact2: vm.contact2)
                                        }
                                    )
                                    
                                    InputWithLabel(
                                        label: "settings.personal_info.phone",
                                        placeHolder: "",
                                        text: $vm.contact2.phone ,
                                        format: .phone(),
                                        restrictions: [
                                            .minLength(min: 10, message: "Debe incluir los 10 dígitos")
                                        ],
                                        onTextChanged: { t in
                                            vm.contact2.phone = t
                                            vm.updateEmergencyContacts(contact1: vm.contact1, contact2: vm.contact2)
                                        }
                                    )
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 10)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .toolbarVisibility(.visible, for:.navigationBar)
            .screenFrame()
            .bg()
            .toolbar {
                
                ToolbarItem(placement: .principal) {
                    TopBarCenter(title: "Profile")
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    SettingsSaveButton(){
                        viewmodel.save(){
                            i("Settings Saved")
                            router?.back()
                        }
                    }
                   
                }
                
            }
            
        }
        
    }
    
    
    func SettingsSaveButton( onTap: (() -> Void)? ) -> some View {
        HStack(alignment: .center, spacing: 12) {
           
            Button{
                
                if let tap = onTap{
                    tap()
                }
                
            }label: {
                
                Text("Save")
                    .dmSansFont(size: 14)
                    .foregroundStyle(Color.roomie.ink)
            }

        }
    }
    
    
    
    
    
    
}

#Preview {
    NavigationStack {
        PersonalInfoScreen(title: "Personal Info")
    }
    .environment(NavigationRouter())
}
