//
//  RoomiesTab.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pestaña que lista los compañeros del piso (roomies), solicitudes de salida e historial de inquilinos.
/// Equivalente en SwiftUI al composable `RoomiesTab` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct RoomiesTab: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(RoomiesViewModel.self) private var vm: RoomiesViewModel?
    public var id: Int = -1

    public init(id: Int = -1) {
        self.id = id
    }

    public var body: some View {
        if let vm {
            content(vm: vm)
        }
    }

    private func content(vm: RoomiesViewModel) -> some View {
        @Bindable var vm = vm

        return VStack(alignment: .leading, spacing: 0) {
            HomeTabHeader(id: id)

            // Contenido scrolleable
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if let property = vm.property {
                        Text(verbatim: summary(vm, property: property))
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.mute)
                            .flatRow()
                    }

                    ForEach(vm.exitRequests) { request in
                        exitCard(request, vm: vm)
                            .padding(.top, 16)
                    }

                    if !vm.members.isEmpty {
                        RoomieSectionHeader(
                            text: "roomies.section.members",
                            rightText: vm.isTitular ? "roomies.section.listings" : ""
                        ) { router?.navigate(to: HomeRoute.ManageListings) }

                        ForEach(vm.members) { member in
                            memberRow(member, vm: vm)
                        }
                    }

                    if let own = vm.members.first(where: vm.canRequestOwnExit) {
                        requestExitCard(own, vm: vm)
                            .padding(.top, 20)
                    }

                    if !vm.history.isEmpty {
                        RoomieSectionHeader(text: "roomies.section.history")

                        ForEach(vm.history) { occupant in
                            historyRow(occupant, vm: vm)
                        }
                    }

                    if vm.isLoading && vm.members.isEmpty {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else if vm.hasLoadedOccupancy && vm.occupancy == nil {
                        Text("roomies.empty")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    }
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .refreshable {
                // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                await Task { await vm.refresh() }.value
            }
        }
        .errorAlert($vm.errorMessage)
        .onAppear {
            // El view model vive más que la tab: mientras tanto se pudo publicar un lugar, salir de la casa o mudarse.
            guard !vm.isLoading else { return }
            Task { await vm.refresh() }
        }
    }

    private func summary(_ vm: RoomiesViewModel, property: PropertySummary) -> String {
        [
            property.name,
            vm.members.isEmpty ? "" : L10n.Roomies.membersCount(vm.members.count),
            vm.history.isEmpty ? "" : L10n.Roomies.pastCount(vm.history.count)
        ].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func memberRow(_ member: HouseOccupant, vm: RoomiesViewModel) -> some View {
        RoomieListItem(
            initial: member.displayName.initials(),
            name: member.displayName,
            sinceDate: L10n.Roomies.since(DateOnlyFormat.monthYear(member.joinedAt)),
            chipText: memberChip(member),
            onTap: vm.canProposeExit(member) ? { openLeave(member, vm: vm) } : nil
        )
    }

    private func requestExitCard(_ member: HouseOccupant, vm: RoomiesViewModel) -> some View {
        Button { openLeave(member, vm: vm) } label: {
            ProfileCard {
                HStack(spacing: 12) {
                    ProfileRow(
                        icon: Image(systemName: "rectangle.portrait.and.arrow.right"),
                        title: L10n.string("roomies.request_exit.title"),
                        subtitle: L10n.string("roomies.request_exit.subtitle"),
                        tileColor: Color.roomie.sand,
                        iconColor: Color.roomie.warn
                    )
                    Image(systemName: "chevron.right")
                        .foregroundStyle(Color.roomie.mute)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func openLeave(_ member: HouseOccupant, vm: RoomiesViewModel) {
        vm.selectRoomie(member)
        router?.navigate(to: vm.isTitular
            ? HomeRoute.LeaveRequest(title: L10n.string("roomies.leave_request.titular_title"))
            : HomeRoute.LeaveRequest())
    }

    private func exitCard(_ request: ExitRequest, vm: RoomiesViewModel) -> some View {
        LeavingRequestNotification(
            request: request,
            name: vm.isTitular ? vm.members.first { $0.userId == request.tenantUserId }?.displayName : nil,
            actions: vm.exitActions(for: request),
            isTitular: vm.isTitular,
            isSubmitting: vm.isSubmitting
        ) { action, date in
            Task { await vm.perform(action, on: request, date: date) }
        }
    }

    private func memberChip(_ member: HouseOccupant) -> String {
        if member.status == .salidaPropuesta { return L10n.string("roomies.chip.exit_proposed") }
        return L10n.string(member.role == .leaseholder ? "roomies.chip.titular" : "roomies.chip.tenant")
    }

    @ViewBuilder
    private func historyRow(_ occupant: HouseOccupant, vm: RoomiesViewModel) -> some View {
        let reviewed = vm.hasReviewed(occupant)
        let period = [occupant.joinedAt, occupant.exitDate]
            .map { DateOnlyFormat.monthYear($0) }
            .filter { !$0.isEmpty }
            .joined(separator: " – ")

        RoomieListItem(
            initial: occupant.displayName.initials(),
            name: occupant.displayName,
            sinceDate: period,
            chipText: L10n.string(reviewed ? "roomies.chip.reviewed" : "roomies.chip.review"),
            onChipTap: reviewed ? nil : {
                vm.selectRoomie(occupant)
                router?.navigate(to: HomeRoute.RateRoomie())
            }
        )
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        RoomiesTab()
            .environment(NavigationRouter())
            .environment(RoomiesViewModel())
    }
}
