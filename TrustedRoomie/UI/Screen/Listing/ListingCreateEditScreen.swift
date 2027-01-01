//
//  ListingCreateEditScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

public enum ListingModeEnum {
    case create
    case edit
    case view
}

/// Pantalla para crear o editar la publicación de un alojamiento.
/// Equivalente en SwiftUI al composable `ListingCreateEditScreen` de Jetpack Compose (`ui.screen.listing`).
@MainActor
public struct ListingCreateEditScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @StateObject private var vm = ListingViewModel()
    @State private var showsDiscard = false
    /// Veces que se intentó guardar con campos vacíos. Desde la primera se marcan.
    @State private var failedAttempts = 0

    private enum FormSection { case info, location }
    
    private let title: String
    private let subtitle: String
    private let mode: ListingModeEnum
    private let listingId: String?

    /// `listingId` es el anuncio por modificar; solo se usa con `mode: .edit`.
    public init(
        title: String = "",
        subTitle: String = "",
        mode: ListingModeEnum = .create,
        listingId: String? = nil
    ) {
        self.title = title
        self.subtitle = subTitle
        self.mode = mode
        self.listingId = listingId
    }

    public var body: some View {
        Group {
            // Las secciones copian sus datos al aparecer, así que esperan a que el anuncio cargue.
            if mode != .edit || vm.isFormReady {
                form
            } else if vm.loadFailed {
                LoadErrorNotice(text: "listing.error.load", spacing: 8) { await load() }
                    .padding(.top, 20)
            } else {
                DashboardSkeleton(loadingText: L10n.string("listing.loading"))
                    .padding(.top, 20)
            }
        }
        .header(title: title, subtitle: subtitle.isEmpty ? nil : subtitle)
        // Salir a mitad del guardado haría que `back()` cierre otra pantalla. Sin el botón del sistema
        // tampoco funciona el gesto de regresar, así que no se salta la alerta.
        .navigationBarBackButtonHidden(vm.isSaving || vm.hasUnsavedChanges)
        .toolbar {
            if vm.hasUnsavedChanges && !vm.isSaving {
                ToolbarItem(placement: .topBarLeading) {
                    Button("common.back", systemImage: "chevron.backward") { showsDiscard = true }
                        .tint(.primary)
                }
            }
        }
        .task { await load() }
        .errorAlert(Binding(get: { vm.errorMessage }, set: { vm.errorMessage = $0 }))
        .alert("listing.discard.title", isPresented: $showsDiscard) {
            Button("listing.discard.keep", role: .cancel) {}
            Button("listing.discard.confirm", role: .destructive) { router?.back() }
        } message: {
            Text("listing.discard.message")
        }
    }

    private func save(_ proxy: ScrollViewProxy) {
        guard let first = vm.missingFields.first else {
            Task { await vm.saveChanges(router: router) }
            return
        }
        failedAttempts += 1
        let section: FormSection = switch first {
        case .title, .price, .rooms: .info
        case .zone, .address, .city: .location
        }
        withAnimation { proxy.scrollTo(section, anchor: .top) }
    }

    private func load() async {
        guard mode == .edit, let listingId else { return }
        await vm.startEditing(id: listingId)
    }

    private var form: some View {
        ScrollViewReader { proxy in
            VStack {
            ScrollView {
                // Sin carga diferida: las secciones guardan lo que se escribe y se perdería al desplazar.
                VStack(spacing: 8) {
                    if mode == .create, sessionManager?.currentUser?.role == .registered {
                        Label("listing.publish.become_titular", image: "shield_check")
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.onPineContainer)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.roomie.pineContainer, in: .rect(cornerRadius: 16))
                    }
                    PublishPhotoItems(vm: vm)
                    PublishListingInfo(listing: $vm.listing, property: $vm.property, showsErrors: failedAttempts > 0)
                        .id(FormSection.info)
                    PublishCurrentAddress(vm: vm, showsErrors: failedAttempts > 0)
                        .id(FormSection.location)

                    BaseListingCardSection(label: "listing.publish.section.details") {
                        Text("listing.publish.details_help")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                    }
                    PublishSharedServices(items: vm.services, onItemsChanged: { items in
                        vm.updateSharedServices(items: items)
                    })
                    PublishAmenities(vm: vm)
                    PublishRules(vm: vm)
                    PublishNearbyPlaces(vm: vm)

                    if mode == .edit {
                        HideListingItem(status: $vm.listing.status, isFull: vm.isFull)
                        
                        Button {
                            router?.presentBottomSheet(.deleteListing(
                                listingTitle: vm.listing.title,
                                onDelete: { Task { await vm.deleteListing(router: router) } }
                            ))
                        } label: {
                            Label("listing.publish.delete_button", systemImage: "trash")
                                .roomieFont(.bodyStrong)
                                .foregroundStyle(Color.roomie.destructive)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.vertical, 10)
                    }
                }
                .padding(.top, 10)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .disabled(vm.isSaving)

            FormErrorText(message: failedAttempts > 0 && !vm.missingFields.isEmpty ? L10n.string("listing.publish.required_missing") : nil)
                // Con otro id, VoiceOver lo vuelve a anunciar en cada intento.
                .id(failedAttempts)

            PublishButton(title: mode == .edit ? "listing.publish.save_changes" : "listing.publish.submit", action: { save(proxy) })
                .formSubmitState(isEnabled: !vm.isSaving && !vm.isLoadingPhotos, isSubmitting: vm.isSaving)
                .padding(.vertical, 12)
            }
        }
    }
}

#Preview {
    ListingCreateEditScreen()
        .environment(NavigationRouter())
}
