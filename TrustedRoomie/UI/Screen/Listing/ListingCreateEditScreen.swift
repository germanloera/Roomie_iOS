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
                VStack(spacing: 12) {
                    Text("listing.error.load")
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                    Button("common.retry") { Task { await load() } }
                        .tint(Color.roomie.pine)
                }
                .padding(.top, 80)
            } else {
                ProgressView()
                    .padding(.top, 80)
            }
        }
        .header(title: title, subtitle: subtitle.isEmpty ? nil : subtitle)
        // Salir a mitad del guardado haría que `back()` cierre otra pantalla.
        .navigationBarBackButtonHidden(vm.isSaving)
        .task { await load() }
        .errorAlert(Binding(get: { vm.errorMessage }, set: { vm.errorMessage = $0 }))
    }

    private func load() async {
        guard mode == .edit, let listingId else { return }
        await vm.startEditing(id: listingId)
    }

    private var form: some View {
        VStack {
            ScrollView {
                LazyVStack(spacing: 8) {
                    if mode == .create, sessionManager?.currentUser?.role == .registered {
                        Label("listing.publish.become_titular", image: "shield_check")
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.onPineContainer)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(Color.roomie.pineContainer, in: .rect(cornerRadius: 16))
                    }
                    PublishPhotoItems(vm: vm)
                    PublishListingInfo(listing: $vm.listing, property: $vm.property)
                    PublishCurrentAddress(vm: vm)
                    PublishSharedServices(items: vm.services, onItemsChanged: { items in
                        vm.updateSharedServices(items: items)
                    })
                    
                    PublishRules(vm: vm)
                    PublishAmenities(vm: vm)
                    PublishNearbyPlaces(vm: vm)
                    
                    if mode == .edit {
                        HideListingItem(status: $vm.listing.status)
                        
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

            PublishButton(title: mode == .edit ? "listing.publish.save_changes" : "listing.publish.submit", action: { Task { await vm.saveChanges(router: router) } })
                .formSubmitState(isEnabled: !vm.isSaving && !vm.isLoadingPhotos, isSubmitting: vm.isSaving)
                .padding(.vertical, 12)
        }
    }
}

#Preview {
    ListingCreateEditScreen()
        .environment(NavigationRouter())
}
