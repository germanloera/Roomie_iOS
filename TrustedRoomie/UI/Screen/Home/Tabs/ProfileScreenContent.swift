//
//  ProfileScreenContent.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Perfil de un usuario con sesión iniciada.
/// Equivalente en SwiftUI al composable `ProfileSessionStartedState` de Jetpack Compose (`ui.screen.home.tabs`).
public struct ProfileSessionStartedState: View {
    @Environment(RoomiesViewModel.self) private var roomiesVM: RoomiesViewModel?
    @State private var vm = StartupViewModel()
    @State private var profileVM = ProfileViewModel()

    public var body: some View {
        ProfileContent(
            // La sesión no se entera de lo que se edita en Datos personales.
            user: profileVM.canEdit ? profileVM.user : vm.user,
            role: vm.userRole,
            isLoaded: profileVM.canEdit,
            isLoading: profileVM.isLoading,
            loadFailed: profileVM.loadFailed,
            averageRating: profileVM.averageRating,
            home: profileVM.home,
            homeListing: profileVM.homeListing,
            phone: profileVM.user.phone,
            emergencyContacts: [profileVM.contact1, profileVM.contact2],
            history: profileVM.history,
            reviews: profileVM.reviews,
            showsLivesHere: profileVM.ownsHome,
            isSavingLivesHere: profileVM.isSavingHome,
            onLivesHereChange: { lives in Task { await profileVM.setLivesInHome(lives) } },
            onReload: { await profileVM.reload() }
        )
        .errorAlert($profileVM.homeErrorMessage)
        .onAppear {
            Task { await profileVM.reload() }
            Task { await roomiesVM?.refreshResidences() }
        }
    }
}

/// Contenido del perfil, separado de los ViewModels para poder previsualizarlo con datos.
struct ProfileContent: View {
    var user: User
    var role: UserRole
    /// Hasta que carga no se afirma que falten el teléfono o las reseñas.
    var isLoaded: Bool
    var isLoading = false
    var loadFailed = false
    var averageRating: Double?
    var home: Property?
    var homeListing: ListingWithProperty?
    var phone: String?
    var emergencyContacts: [EmergencyContact] = []
    var history: [TenantResidenceHistory] = []
    var reviews: [Review] = []
    var showsLivesHere = false
    var isSavingLivesHere = false
    var onLivesHereChange: (Bool) -> Void = { _ in }
    var onReload: () async -> Void = {}

    private var showsContact: Bool {
        isLoaded && (role != .registered || !phone.orEmpty.isEmpty)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Fuera de la lista: ella conserva su posición y el aviso quedaría oculto arriba.
            if loadFailed {
                LoadErrorNotice(spacing: 8) { await onReload() }
                    .disabled(isLoading)
                    .padding(.bottom, 8)
            }

            ScrollView {
                DashboardGrid {
                    UserCard(
                        user: user,
                        role: role,
                        zone: home?.zone ?? "",
                        averageRating: averageRating,
                        reviewCount: isLoaded ? reviews.count : nil
                    )
                    .padding(.top, 4)
                } blocks: {
                    blocks
                }
            }
            .scrollIndicators(.hidden)
            .refreshable {
                // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                await Task { await onReload() }.value
            }
        }
    }

    @ViewBuilder
    private var blocks: some View {
        if !isLoaded && !loadFailed {
            ProgressView().frame(maxWidth: .infinity).padding(.vertical, 24)
        }

        if let home {
            ProfileCurrentAddress(home: home, listing: homeListing)
        }

        if role == .leaseholder, showsLivesHere, let home {
            ProfileIsLeaseHolderInAddress(
                isLivingHere: home.ownerLivesInProperty,
                isSaving: isSavingLivesHere,
                onChange: onLivesHereChange
            )
        }

        if role == .registered || role == .leaseholder {
            ProfilePublishPlaceItem(showsMyListings: role == .leaseholder)
        }

        if showsContact {
            ProfileContactSection(phone: phone, emergencyContacts: emergencyContacts)
        }

        ProfileHistory(history: history)

        ProfileResidenceReviews()

        if isLoaded {
            ProfileReviewsSection(reviews: reviews)
        }
    }
}

#Preview("Titular") {
    ProfileContent(
        user: User(name: "Mariana Ruiz", nickname: "Mar", role: .leaseholder, verified: true),
        role: .leaseholder,
        isLoaded: true,
        averageRating: 4.5,
        home: Property(exactAddress: "Orizaba 140, Roma Norte, Cuauhtémoc, CDMX", zone: "Roma Norte", city: "CDMX"),
        homeListing: ListingWithProperty(id: "1"),
        phone: "5512345678",
        emergencyContacts: [
            EmergencyContact(name: "Luis Ruiz", relation: "Hermano", phone: "5587654321"),
            EmergencyContact(name: "Eva Hernández", relation: "Madre", phone: "5511223344")
        ],
        history: [
            TenantResidenceHistory(id: "1", propertyName: "Narvarte Poniente", period: "mar 2024 – dic 2025"),
            TenantResidenceHistory(id: "2", propertyName: "Col. del Valle", period: "ene 2022 – feb 2024")
        ],
        reviews: [
            Review(id: "1", stars: 5, comment: "Muy ordenada, siempre pagó a tiempo y avisaba de todo.", author: OccupantUser(name: "Andrea Mora")),
            Review(id: "2", stars: 4, comment: "Buena roomie, respetuosa con los horarios.", author: OccupantUser(name: "Diego Salas"))
        ],
        showsLivesHere: true
    )
    .padding(.horizontal, 20)
    .bg()
}

#Preview("Registrado sin datos") {
    ProfileContent(user: User(name: "Ana López", role: .registered), role: .registered, isLoaded: true)
    .padding(.horizontal, 20)
    .bg()
}

#Preview("Sin anuncio, teléfono ni reseñas") {
    ProfileContent(
        user: User(name: "Diego Salas", role: .tenant),
        role: .tenant,
        isLoaded: true,
        home: Property(exactAddress: "Orizaba 140", zone: "Roma Norte", city: "CDMX")
    )
    .padding(.horizontal, 20)
    .bg()
}

#Preview("Error en la primera carga") {
    ProfileContent(user: User(name: "Ana López", role: .tenant), role: .tenant, isLoaded: false, loadFailed: true)
        .padding(.horizontal, 20)
        .bg()
}
