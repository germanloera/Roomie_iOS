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
    @StateObject private var vm = ListingViewModel()
    
    var title = ""
    var subtitle = ""
    var mode : ListingModeEnum = .create
 

    public init(
        title: String = "",
        subTitle: String = "",
        mode : ListingModeEnum = .create
    ) {
        self.title = title
        self.subtitle = subTitle
        self.mode = mode
    }

    public var body: some View {
        VStack {
            ScrollView {
                LazyVStack(spacing: 8) {
                    PublishPhotoItems()
                    PublishListingInfo(listing: $vm.listing, property: $vm.property)
                    PublishCurrentAddress(vm: vm)
                    PublishSharedServices(items: vm.services, onItemsChanged: { items in
                        vm.updateSharedServices(items: items)
                    })
                    
                    PublishRules(vm: vm)
                    PublishAmenities(vm: vm)
                    PublishNearbyPlaces(vm: vm)
                    
                    if mode == .edit {
                        HideListingItem()
                        
                        BaseSimpleButton(
                            text: "listing.publish.delete_button",
                            textColor: Color.roomie.destructive,
                            borderColor: Color.roomie.destructive
                        ) {
                            /*if let onDeleteTap {
                             onDeleteTap()
                             } else {
                             // Presenta el BottomSheet de confirmación de eliminación según paridad
                             router?.presentBottomSheet(
                             .deleteListing(
                             listingTitle: "Cuarto luminoso en la Roma Norte",
                             onDelete: {
                             router?.dismissBottomSheet()
                             router?.pop()
                             },
                             onCancel: {
                             router?.dismissBottomSheet()
                             }
                             )
                             )
                             } */
                        }
                        .padding(.vertical, 10)
                        
                    }
                    
                    
                }
                .padding(.top, 10)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .screenSetup(config: ScreenConfig(title: title, subtitle: subtitle))

            PublishButton(action: { vm.saveChanges(router: router) })
                .disabled(vm.isSaving)
                .opacity(vm.isSaving ? 0.6 : 1)
                .overlay {
                    if vm.isSaving {
                        ProgressView()
                    }
                }
                .padding(.vertical, 12)
        }
        .alert(
            "common.error",
            isPresented: Binding(
                get: { vm.errorMessage != nil },
                set: { if !$0 { vm.errorMessage = nil } }
            )
        ) {
            Button("common.accept", role: .cancel) { }
        } message: {
            Text(vm.errorMessage ?? "")
        }
    }
}

#Preview {
    ListingCreateEditScreen()
        .environment(NavigationRouter())
}
