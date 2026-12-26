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
            HomeTabHeader(id: id, title: vm.property?.name, subtitle: headerSubtitle(vm))

            // Contenido scrolleable
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(vm.exitRequests) { request in
                        exitCard(request, vm: vm)
                    }

                    if !vm.members.isEmpty {
                        RoomieSectionHeader(text: "roomies.section.members")

                        ForEach(vm.members) { member in
                            memberRow(member, vm: vm)
                        }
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
                            .font(.dmSans(.regular, size: 14))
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

    private func headerSubtitle(_ vm: RoomiesViewModel) -> String? {
        guard let property = vm.property else { return nil }
        guard !vm.members.isEmpty else { return property.location }
        return "\(property.location) · \(L10n.Roomies.membersCount(vm.members.count))"
    }

    @ViewBuilder
    private func memberRow(_ member: HouseOccupant, vm: RoomiesViewModel) -> some View {
        let openLeave = {
            vm.selectRoomie(member)
            router?.navigate(to: vm.isTitular
                ? HomeRoute.LeaveRequest(title: L10n.string("roomies.leave_request.titular_title"))
                : HomeRoute.LeaveRequest())
        }
        let canRequestOwnExit = vm.canRequestOwnExit(member)

        RoomieListItem(
            initial: member.displayName.initials(),
            name: member.displayName,
            sinceDate: L10n.Roomies.since(DateOnlyFormat.monthYear(member.joinedAt)),
            chipText: memberChip(member, canRequestOwnExit: canRequestOwnExit),
            onChipTap: canRequestOwnExit ? openLeave : nil,
            onTap: vm.canProposeExit(member) ? openLeave : nil
        )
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

    private func memberChip(_ member: HouseOccupant, canRequestOwnExit: Bool) -> String {
        if canRequestOwnExit { return L10n.string("roomies.chip.request_exit") }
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
