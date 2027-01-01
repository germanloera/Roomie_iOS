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
    @State private var showsSecondContact = false
    private var title = ""
    public var onBackTap: (() -> Void)?
    
    public init(title: String, onBackTap: (() -> Void)? = nil) {
        self.onBackTap = onBackTap
        self.title = title
    }
    
    public var body: some View {
        @Bindable var vm = viewmodel
        VStack {
            if vm.canEdit {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 13) {
                    
                        if vm.canEdit {
                            HStack(spacing: 12) {
                                InitialsAvatar(initials: vm.user.name.initials(), size: 52)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(vm.user.name)
                                        .roomieFont(.heading)
                                        .foregroundStyle(Color.roomie.ink)
                                    // Es el correo de la cuenta: aquí no se cambia.
                                    Text(vm.user.email)
                                        .roomieFont(.caption)
                                        .foregroundStyle(Color.roomie.mute)
                                }
                            }
                            .padding(.bottom, 4)
                        }

                        InputWithLabel(
                            label: "settings.personal_info.first_name",
                            text: $vm.user.name,
                            onTextChanged: { viewmodel.setName($0) }
                        )
                        InputWithLabel(
                            label: "settings.personal_info.nickname",
                            text: $vm.user.nickname.orEmpty,
                            onTextChanged: { viewmodel.setNickname($0) }
                        )
                        InputWithLabel(
                            label: "settings.personal_info.phone",
                            text: $vm.user.phone.orEmpty,
                            format: .phone(),
                            restrictions: phoneRestrictions,
                            onTextChanged: { viewmodel.setPhone($0) }
                        )

                        BaseListingCardSection(label: "settings.personal_info.emergency_contacts") {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("settings.personal_info.emergency_disclaimer")
                                    .roomieFont(.caption)
                                    .foregroundStyle(Color.roomie.mute)

                                contactTitle("settings.personal_info.contact_1")
                                contactFields($vm.contact1)

                                if showsSecondContact {
                                    HStack {
                                        contactTitle("settings.personal_info.contact_2")
                                        Spacer()
                                        Button("settings.personal_info.remove_contact") {
                                            vm.contact2 = vm.contact2.copy(name: "", relation: "", phone: "")
                                            showsSecondContact = false
                                        }
                                        .roomieFont(.captionStrong)
                                        .tint(Color.roomie.destructive)
                                        .frame(minHeight: 44)
                                    }
                                    .padding(.top, 8)
                                    contactFields($vm.contact2)
                                } else {
                                    Button { showsSecondContact = true } label: {
                                        Label("settings.personal_info.add_contact", systemImage: "plus")
                                            .roomieFont(.bodyStrong)
                                            .foregroundStyle(Color.roomie.pine)
                                            .frame(minHeight: 44)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 10)
                    .padding(.bottom, 20)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .disabled(vm.isSaving)
                .onChange(of: [vm.contact2.name, vm.contact2.relation, vm.contact2.phone].joined(), initial: true) { _, text in
                    if !text.isEmpty { showsSecondContact = true }
                }
            } else {
                Group {
                    if vm.loadFailed {
                        LoadErrorNotice(spacing: 8) { await vm.reload() }
                    } else {
                        DashboardSkeleton(loadingText: L10n.string("common.loading"))
                    }
                }
                .padding(.top, 20)
                .frame(maxHeight: .infinity, alignment: .top)
            }

            PublishButton {
                viewmodel.save {
                    i("Settings Saved")
                    router?.back()
                }
            }
            .formSubmitState(isEnabled: vm.canEdit && !vm.isSaving, isSubmitting: vm.isSaving)
            .padding(.vertical, 12)
        }
        .errorAlert($vm.errorMessage)
        // Salir a mitad del guardado haría que `back()` cierre otra pantalla.
        .navigationBarBackButtonHidden(vm.isSaving)
        .header(title: self.title.isEmpty ? L10n.string("settings.personal_info.title") : self.title)
    }

    private var phoneRestrictions: [InputRestriction] {
        [.minLength(min: 10, message: L10n.string("validation.phone_digits"))]
    }

    private func contactTitle(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .roomieFont(.bodyStrong)
            .foregroundStyle(Color.roomie.ink)
    }

    @ViewBuilder
    private func contactFields(_ contact: Binding<EmergencyContact>) -> some View {
        InputWithLabel(label: "settings.personal_info.first_name", text: contact.name)
        InputWithLabel(label: "settings.personal_info.relationship", text: contact.relation)
        InputWithLabel(
            label: "settings.personal_info.phone",
            text: contact.phone,
            format: .phone(),
            restrictions: phoneRestrictions
        )
    }
}

#Preview {
    NavigationStack {
        PersonalInfoScreen(title: "Personal Info")
    }
    .environment(NavigationRouter())
}
