//
//  BottomSheetGraph.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Representa las rutas de BottomSheet modales disponibles en la aplicación.
public enum BottomSheetRoute: Identifiable {
    case logout(userEmail: String, onLogout: (() -> Void)? = nil, onCancel: (() -> Void)? = nil)
    case deleteListing(listingTitle: String = L10n.string("sample.listing_title"), onDelete: (() -> Void)? = nil, onCancel: (() -> Void)? = nil)
    case notifyLeave(reason: String = LeaveReason.cambioDeCiudad.label, onConfirm: (() -> Void)? = nil, onCancel: (() -> Void)? = nil)
    case updateRent(onNotify: ((String, String) -> Void)? = nil)
    case custom(id: String = UUID().uuidString, showDragHandle: Bool = true, canDismiss: () -> Bool = { true }, content: AnyView)

    public var id: String {
        switch self {
        case .logout(let email, _, _):
            return "logout_\(email)"
        case .deleteListing(let title, _, _):
            return "deleteListing_\(title)"
        case .notifyLeave(let reason, _, _):
            return "notifyLeave_\(reason)"
        case .updateRent:
            return "updateRent"
        case .custom(let id, _, _, _):
            return "custom_\(id)"
        }
    }
}

/// Modificador de vista que conecta el `activeBottomSheet` del `NavigationRouter` con la presentación de `BaseBottomSheet`.
public struct BottomSheetGraphModifier: ViewModifier {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public func body(content: Content) -> some View {
        content
            .overlay {
                if let router, let route = router.activeBottomSheet {
                    ZStack {
                        switch route {
                        case .logout(let email, let onLogout, let onCancel):
                            BaseBottomSheet(
                                isPresented: Binding(
                                    get: { router.activeBottomSheet != nil },
                                    set: { if !$0 { router.dismissBottomSheet() } }
                                ),
                                showDragHandle: false,
                                onDismissRequest: {
                                    router.dismissBottomSheet()
                                    onCancel?()
                                }
                            ) {
                                LogoutBottomSheetContent(
                                    userEmail: email,
                                    onClose: {
                                        router.dismissBottomSheet()
                                        onCancel?()
                                    },
                                    onCancel: {
                                        router.dismissBottomSheet()
                                        onCancel?()
                                    },
                                    onLogout: {
                                        router.dismissBottomSheet()
                                        onLogout?()
                                    }
                                )
                            }

                        case .deleteListing(let title, let onDelete, let onCancel):
                            BaseBottomSheet(
                                isPresented: Binding(
                                    get: { router.activeBottomSheet != nil },
                                    set: { if !$0 { router.dismissBottomSheet() } }
                                ),
                                showDragHandle: false,
                                onDismissRequest: {
                                    router.dismissBottomSheet()
                                    onCancel?()
                                }
                            ) {
                                DeleteListingBottomSheetContent(
                                    listingTitle: title,
                                    onClose: {
                                        router.dismissBottomSheet()
                                        onCancel?()
                                    },
                                    onCancel: {
                                        router.dismissBottomSheet()
                                        onCancel?()
                                    },
                                    onDelete: {
                                        router.dismissBottomSheet()
                                        onDelete?()
                                    }
                                )
                            }

                        case .notifyLeave(let reason, let onConfirm, let onCancel):
                            BaseBottomSheet(
                                isPresented: Binding(
                                    get: { router.activeBottomSheet != nil },
                                    set: { if !$0 { router.dismissBottomSheet() } }
                                ),
                                showDragHandle: false,
                                onDismissRequest: {
                                    router.dismissBottomSheet()
                                    onCancel?()
                                }
                            ) {
                                NotifyLeaveBottomSheetContent(
                                    reason: reason,
                                    onClose: {
                                        router.dismissBottomSheet()
                                        onCancel?()
                                    },
                                    onCancel: {
                                        router.dismissBottomSheet()
                                        onCancel?()
                                    },
                                    onConfirm: {
                                        router.dismissBottomSheet()
                                        onConfirm?()
                                    }
                                )
                            }

                        case .updateRent(let onNotify):
                            BaseBottomSheet(
                                isPresented: Binding(
                                    get: { router.activeBottomSheet != nil },
                                    set: { if !$0 { router.dismissBottomSheet() } }
                                ),
                                showDragHandle: false,
                                onDismissRequest: {
                                    router.dismissBottomSheet()
                                }
                            ) {
                                UpdateRentBottomSheetContent(
                                    onClose: {
                                        router.dismissBottomSheet()
                                    },
                                    onNotify: { newAmount, comment in
                                        router.dismissBottomSheet()
                                        onNotify?(newAmount, comment)
                                    }
                                )
                            }

                        case .custom(_, let showDragHandle, let canDismiss, let customView):
                            BaseBottomSheet(
                                isPresented: Binding(
                                    get: { router.activeBottomSheet != nil },
                                    set: { if !$0, canDismiss() { router.dismissBottomSheet() } }
                                ),
                                showDragHandle: showDragHandle,
                                onDismissRequest: {
                                    if canDismiss() { router.dismissBottomSheet() }
                                }
                            ) {
                                customView
                            }
                        }
                    }
                    .ignoresSafeArea()
                    .transition(.identity)
                }
            }
    }
}

public extension View {
    /// Inyecta el soporte de BottomSheets globales al grafo de navegación usando `NavigationRouter`.
    func BottomSheetGraph() -> some View {
        modifier(BottomSheetGraphModifier())
    }
}
