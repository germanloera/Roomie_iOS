//
//  RoomiesTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Quién vive en la casa, las solicitudes de salida, las invitaciones del titular y el historial de inquilinos.
/// Equivalente en SwiftUI al composable `RoomiesTab` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct RoomiesTab: View {
    @Environment(RoomiesViewModel.self) private var vm: RoomiesViewModel?
    public var id: Int = -1

    public init(id: Int = -1) {
        self.id = id
    }

    public var body: some View {
        if let vm {
            RoomiesContent(vm: vm, id: id)
                .onAppear {
                    // El view model vive más que la tab: mientras tanto se pudo publicar un lugar, salir de la casa o mudarse.
                    guard !vm.isLoading else { return }
                    Task { await vm.refresh() }
                }
        }
    }
}

private struct RoomiesContent: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(\.openURL) private var openURL
    @Bindable var vm: RoomiesViewModel
    var id = HomeTabsTenantLeaseholder.roomies.id
    @State private var scroll = ScrollPosition()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeTabHeader(id: id)

            // Fuera de la lista: ella conserva su posición y el aviso quedaría oculto arriba.
            if vm.loadFailed {
                LoadErrorNotice(spacing: 8) { await vm.refresh() }
                    .disabled(vm.isLoading)
                    .padding(.bottom, 8)
            }

            if vm.hasLoadedOccupancy && vm.occupancy == nil {
                list {
                    Text("roomies.empty")
                        .roomieFont(.body)
                        .foregroundStyle(Color.roomie.mute)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                }
            } else if !vm.members.isEmpty {
                list {
                    DashboardGrid {
                        hero
                    } blocks: {
                        ForEach(vm.exitRequests) { exitCard($0) }
                        membersSection
                        contactsSection
                        invitationsSection
                        historySection
                    }
                }
                .scrollPosition($scroll)
                .onChange(of: vm.exitRequests) { old, new in
                    // Entra arriba, y la lista, que conserva su posición, la dejaría oculta.
                    if !Set(new).isSubset(of: old) { scroll.scrollTo(edge: .top) }
                }
            } else if !vm.loadFailed {
                ScrollView {
                    DashboardSkeleton(loadingText: L10n.string("home.loading"))
                }
                .scrollDisabled(true)
            }
        }
        .errorAlert($vm.errorMessage)
    }

    private func list(@ViewBuilder content: () -> some View) -> some View {
        ScrollView(content: content)
            .scrollIndicators(.hidden)
            .refreshable {
                // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                await Task { await vm.refresh() }.value
            }
    }

    // MARK: - Tarjeta principal

    /// Solo el titular tiene acción: invitar, que se hace desde un chat.
    private var hero: some View {
        let pending = vm.pendingInvitationsCount
        let message = pending > 0
            ? L10n.Roomies.pendingInvitations(pending)
            : L10n.string("roomies.hero.invite_hint")
        return HeroCard(
            label: L10n.string("roomies.hero.label"),
            value: L10n.Roomies.membersCount(vm.members.count),
            message: vm.isTitular ? message : nil,
            actionText: vm.isTitular ? L10n.string("roomies.hero.view_chats") : nil
        ) { router?.navigate(to: HomeRoute.Chats) }
    }

    // MARK: - Salidas

    private func exitCard(_ request: ExitRequest) -> some View {
        LeavingRequestNotification(
            request: request,
            name: vm.isTitular ? vm.members.first { $0.userId == request.tenantUserId }?.displayName : nil,
            actions: vm.exitActions(for: request),
            isTitular: vm.isTitular,
            debt: vm.debt(for: request),
            isSubmitting: vm.isSubmitting
        ) { action, date in
            Task { await vm.perform(action, on: request, date: date) }
        }
    }

    private func openLeave(_ member: HouseOccupant) {
        vm.selectRoomie(member)
        router?.navigate(to: vm.isTitular
            ? HomeRoute.LeaveRequest(title: L10n.string("roomies.leave_request.titular_title"))
            : HomeRoute.LeaveRequest())
    }

    // MARK: - Integrantes

    private var membersSection: some View {
        DashboardSection(
            title: L10n.string("roomies.section.members"),
            actionText: vm.isTitular ? L10n.string("roomies.section.listings") : nil,
            action: { router?.navigate(to: HomeRoute.ManageListings) }
        ) {
            ForEach(vm.members) { member in
                RoomieListItem(
                    initial: member.displayName.initials(),
                    name: member.displayName,
                    sinceDate: L10n.Roomies.since(DateOnlyFormat.monthYear(member.joinedAt)),
                    chipText: memberChip(member),
                    onTap: vm.canProposeExit(member) ? { openLeave(member) } : nil
                )
            }

            if let own = vm.members.first(where: vm.canRequestOwnExit) {
                FlatRow(
                    title: L10n.string("roomies.request_exit.title"),
                    subtitle: L10n.string("roomies.request_exit.subtitle"),
                    action: { openLeave(own) },
                    leading: {
                        IconCircle(
                            systemName: "rectangle.portrait.and.arrow.right",
                            size: 30,
                            tint: Color.roomie.onClayContainer,
                            background: Color.roomie.clayContainer
                        )
                        // Alinea el texto con el de los integrantes, que va más cerca del avatar.
                        .padding(.trailing, -4)
                    }
                )
            }
        }
    }

    private func memberChip(_ member: HouseOccupant) -> String {
        if member.status == .salidaPropuesta { return L10n.string("roomies.chip.exit_proposed") }
        return L10n.string(member.role == .leaseholder ? "roomies.chip.titular" : "roomies.chip.tenant")
    }

    // MARK: - Números compartidos

    @ViewBuilder
    private var contactsSection: some View {
        if vm.contacts != nil && vm.members.count > 1 {
            let shared = vm.sharedContacts
            DashboardSection(
                title: L10n.string("settings.personal_info.contact_title"),
                actionText: vm.sharesOwnContacts ? nil : L10n.string("roomies.contacts.share"),
                action: { router?.navigate(to: SettingsRoute.PrivacyScreen()) },
                emptyText: shared.isEmpty ? L10n.string("roomies.contacts.empty") : nil
            ) {
                ForEach(shared, id: \.member.id) { member, contact in
                    contactRow(member, phone: contact.phone)

                    if !contact.emergencyContacts.isEmpty {
                        EmergencyContactsCard(contacts: contact.emergencyContacts, onCall: call)
                            .padding(.vertical, 8)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func contactRow(_ member: HouseOccupant, phone: String?) -> some View {
        let avatar = InitialsAvatar(initials: member.displayName.initials())
            // Alinea el nombre con el de los integrantes, que va más cerca del avatar.
            .padding(.trailing, -4)
        if let phone {
            FlatRow(
                title: member.displayName,
                showsChevron: false,
                action: { call(phone) },
                leading: { avatar },
                detail: {
                    FormattedText(text: phone, format: .phone())
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(Color.roomie.pine)
                }
            )
            .accessibilityHint("roomies.contacts.call")
        } else {
            FlatRow(title: member.displayName, leading: { avatar })
        }
    }

    /// iOS pide confirmación antes de llamar.
    private func call(_ phone: String) {
        guard let url = URL(string: "tel:\(InputFormat.phone().sanitizeToRaw(phone))") else { return }
        openURL(url)
    }

    // MARK: - Invitaciones

    /// Todas: Inicio solo muestra las que siguen sin respuesta.
    @ViewBuilder
    private var invitationsSection: some View {
        if vm.isTitular, let invitations = vm.invitations {
            DashboardSection(
                title: L10n.string("home.section.invitations"),
                emptyText: invitations.isEmpty ? L10n.string("roomies.invitations.empty") : nil
            ) {
                ForEach(invitations) { invitation in
                    InvitationListItem(invitation: invitation) {
                        router?.navigate(to: HomeRoute.InvitationDetail(id: invitation.id))
                    }
                }
            }
        }
    }

    // MARK: - Historial

    @ViewBuilder
    private var historySection: some View {
        if !vm.history.isEmpty {
            DashboardSection(title: L10n.string("roomies.section.history")) {
                ForEach(vm.history) { historyRow($0) }
            }
        }
    }

    private func historyRow(_ occupant: HouseOccupant) -> some View {
        let target = vm.reviewTarget(for: occupant)
        let reviewed = vm.hasReviewed(target)

        return RoomieListItem(
            initial: occupant.displayName.initials(),
            name: occupant.displayName,
            sinceDate: DateOnlyFormat.period(from: occupant.joinedAt, to: occupant.exitDate),
            chipText: L10n.string(reviewed ? "roomies.chip.reviewed" : "roomies.chip.review"),
            onChipTap: reviewed ? nil : {
                vm.selectReview(target)
                router?.navigate(to: HomeRoute.RateRoomie())
            }
        )
    }
}

#if DEBUG
/// Los estados que una cuenta real rara vez tiene a la vez.
struct RoomiesPreview: View {
    let vm: RoomiesViewModel

    var body: some View {
        RoomiesContent(vm: vm)
            .screenFrame()
            .bg()
            .environment(vm)
    }
}

#Preview("Titular") { RoomiesPreview(vm: .preview(.leaseholder)) }
#Preview("Inquilino") { RoomiesPreview(vm: .preview(.tenant)) }
#Preview("Sin invitaciones") { RoomiesPreview(vm: .preview(.leaseholder, invitations: [])) }
#Preview("Primera carga") { RoomiesPreview(vm: .preview(nil)) }
#Preview("Error") { RoomiesPreview(vm: .preview(.leaseholder, invitations: nil, loadFailed: true)) }
#Preview("Error en la primera carga") { RoomiesPreview(vm: .preview(nil, loadFailed: true)) }
#endif
