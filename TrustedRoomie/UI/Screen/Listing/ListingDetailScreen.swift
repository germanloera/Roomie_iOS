//
//  ListingDetailScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/9/26.
//

import SwiftUI
import Observation

/// Pantalla de detalle de un alojamiento con fotos, información, reglas, amenidades, lugares cercanos y reseñas.
/// Equivalente en SwiftUI al composable `ListingDetailScreen` de Jetpack Compose (`ui.screen.listing`).
@MainActor
public struct ListingDetailScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @StateObject private var vm = ListingViewModel()

    public var onBackTap: (() -> Void)?
    public var onContactTap: (() -> Void)?
    public var selectedId = ""
    @State private var listing: ListingWithProperty
    @State private var hasLoadedInfo = false

    public init(
        id: String,
        listing: ListingWithProperty,
        onBackTap: (() -> Void)? = nil,
        onContactTap: (() -> Void)? = nil
    ) {
        self.selectedId = id
        self._listing = State(initialValue: listing)
        self.onBackTap = onBackTap
        self.onContactTap = onContactTap
    }

    public var body: some View {
        VStack {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ListingPhotoSection(photoUrls: photoUrls)
                    ListingInfoSection(status: (listing.isFull ? L10n.string("listing.status.full") : listing.status?.label)?.uppercased() ?? "-",
                                       rating: vm.averageStars.map { Float($0) },
                                       title :self.listing.name.orEmpty,
                                       price: listing.price.map { $0.currencyText(listing.currency) } ?? "",
                                       roomsInfo: listing.availableSpots.map(L10n.Listing.availableSpots) ?? "",
                                       locationDetails : locationDetails,
                                       vm: vm)
                    if !listing.description.isBlank {
                        FlatSection(title: L10n.string("listing.publish.description_label")) {
                            Text(listing.description.orEmpty)
                                .roomieFont(.body)
                                .foregroundStyle(Color.roomie.mute)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    if !vm.services.isEmpty {
                        ListingMonthlyPaymentCard(items: vm.services.enumerated().map { index, service in
                            MonthlyPaymentItem(
                                id: service.id ?? "\(index)",
                                item: service.name,
                                amount: service.amount.currencyText(listing.currency)
                            )
                        })
                    }
                    if !hasLoadedInfo {
                        ProgressView().padding(.vertical, 24)
                    }
                    ListingAmenitiesCard(vm: vm)
                    ListingRulesCard(vm: vm)
                    ListingLocationSection(vm: vm, listing: listing)
                    ListingClosePlacesCard(vm: vm)
                    if isSignedIn {
                        ListingPlaceReviews(
                            owner: vm.owner,
                            reviews: vm.reviews,
                            placeName: listing.name.orEmpty
                        )
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .header(title: listing.name) {
                
            }
            contactBar
        }
        .bg()
        .errorAlert(Binding(get: { vm.contactError }, set: { vm.contactError = $0 }))
        .onDisappear {
            vm.endContact()
        }
        // Si un invitado inicia sesión y vuelve, se cargan también el titular y las reseñas.
        .task(id: LoadKey(id: selectedId, isSignedIn: isSignedIn)) {
            // Leído como invitado, el anuncio llega sin su titular.
            if isSignedIn && listing.userId == nil { await reloadListing() }
            await vm.loadListingInfo(id: selectedId, propertyId: listing.propertyId, includeReviews: isSignedIn)
            hasLoadedInfo = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .listingsChanged)) { _ in
            Task {
                await reloadListing()
                await vm.loadListingInfo(id: selectedId, propertyId: listing.propertyId, includeReviews: isSignedIn)
            }
        }
    }

    private struct LoadKey: Equatable {
        let id: String
        let isSignedIn: Bool
    }

    private func reloadListing() async {
        if let current = await vm.currentListing(id: selectedId) { listing = current }
    }

    private var isOwner: Bool {
        isSignedIn && listing.isOwned(by: sessionManager?.userId)
    }

    /// Solo con cuenta se muestran el titular y las reseñas.
    private var isSignedIn: Bool {
        if case .authenticated = sessionManager?.session { return true }
        return false
    }

    private var photoUrls: [String] {
        vm.photos.isEmpty ? [listing.coverPhotoUrl].compactMap { $0 } : vm.photos.map(\.photoUrl)
    }

    /// "Zona, Ciudad", sin las partes vacías.
    private var locationDetails: String {
        [listing.zone, listing.city].filter { !$0.isBlank }.map(\.orEmpty).joined(separator: ", ")
    }

    /// Solo REGISTERED puede contactar. Sin sesión se invita a entrar; los demás roles no ven el botón.
    @ViewBuilder
    private var contactBar: some View {
        switch sessionManager?.session {
        case .authenticated where isOwner:
            BottomCTAButton(text: "listing.edit.title", color: Color.roomie.pineFill) {
                router?.navigate(to: HomeRoute.EditListing(id: selectedId))
            }
            .padding(.vertical, 12)
        case .guest, .anonymous, .error:
            ContactButton(onContactTap: onContactTap)
        case .authenticated where sessionManager?.userRole == .registered:
            ContactButton(
                buttonText: "listing.detail.contact",
                helperText: "",
                iconName: "message",
                isLoading: vm.isContacting
            ) {
                vm.contact(listingId: selectedId, router: router)
            }
        default:
            EmptyView()
        }
    }
}
// qemu+ssh://ger@192.168.86.30/system
// qemu+ssh://ger@192.168.86.202/system



/// Barra inferior con botón de contacto e información de autenticación.
/// Equivalente en SwiftUI al composable `ContactButton` de Jetpack Compose (`ui.screen.listing`).
public struct ContactButton: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var buttonText: LocalizedText
    public var helperText: LocalizedText
    public var iconName: String
    public var buttonColor: Color
    public var isLoading: Bool
    public var onContactTap: (() -> Void)?

    public init(
        buttonText: LocalizedText = "listing.detail.contact_login",
        helperText: LocalizedText = "listing.detail.contact_helper",
        iconName: String = "lock_white",
        buttonColor: Color = Color.roomie.clayFill,
        isLoading: Bool = false,
        onContactTap: (() -> Void)? = nil
    ) {
        self.buttonText = buttonText
        self.helperText = helperText
        self.iconName = iconName
        self.buttonColor = buttonColor
        self.isLoading = isLoading
        self.onContactTap = onContactTap
    }

    public init(
        buttonText: String,
        helperText: String = "",
        iconName: String = "lock_white",
        buttonColor: Color = Color.roomie.clayFill,
        onContactTap: (() -> Void)? = nil
    ) {
        self.init(
            buttonText: LocalizedText(buttonText),
            helperText: LocalizedText(helperText),
            iconName: iconName,
            buttonColor: buttonColor,
            onContactTap: onContactTap
        )
    }

    public var body: some View {
        VStack(spacing: 0) {
            Divider()
                .background(Color.roomie.line)

            VStack(alignment: .center, spacing: 4) {
                GreenCTAButton(
                    text: buttonText,
                    iconName: iconName,
                    color: buttonColor
                ) {
                    if let onContactTap {
                        onContactTap()
                    } else {
                        router?.navigate(to: OnboardingRoute.Login)
                    }
                }
                .frame(maxWidth: .infinity)
                .formSubmitState(isEnabled: !isLoading, isSubmitting: isLoading)

                if !helperText.isEmpty {
                    helperText.text
                        .roomieFont(.caption)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Color.roomie.paper)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview("Sin coordenadas ni descripción") {
    NavigationStack {
        ListingDetailScreen(id: "", listing: ListingWithProperty(
            name: "Prueba iOS", zone: "Roma Norte", city: "Ciudad de México", price: 6500, status: .disponible
        ))
    }
    .environment(NavigationRouter())
}
