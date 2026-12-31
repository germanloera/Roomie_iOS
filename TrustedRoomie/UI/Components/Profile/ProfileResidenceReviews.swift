//
//  ProfileResidenceReviews.swift
//  TrustedRoomie
//

import SwiftUI

/// Casas donde el usuario vive o vivió como inquilino, para reseñar el lugar y a su titular.
/// Está en el perfil porque la tab Roomies desaparece al mudarse.
struct ProfileResidenceReviews: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @Environment(RoomiesViewModel.self) private var vm: RoomiesViewModel?

    var body: some View {
        if let vm, !vm.residences.isEmpty {
            DashboardSection(title: L10n.string("profile.residences.title")) {
                ForEach(vm.residences, id: \.propertyId) { residence in
                    row(
                        residence.placeTarget,
                        detail: DateOnlyFormat.period(from: residence.joinedAt, to: residence.exitDate),
                        subtitle: "roomies.rate.subtitle_place",
                        vm: vm
                    )
                    row(
                        residence.titularTarget,
                        detail: "\(L10n.string("roomies.chip.titular")) · \(residence.name)",
                        subtitle: "roomies.rate.subtitle_titular",
                        vm: vm
                    )
                }
            }
        }
    }

    private func row(_ target: ReviewTarget, detail: String, subtitle: String, vm: RoomiesViewModel) -> some View {
        let reviewed = vm.hasReviewed(target)
        return RoomieListItem(
            initial: target.name.initials(),
            name: target.name,
            sinceDate: detail,
            chipText: L10n.string(reviewed ? "roomies.chip.reviewed" : "roomies.chip.review"),
            onChipTap: reviewed ? nil : {
                vm.selectReview(target)
                router?.navigate(to: HomeRoute.RateRoomie(subtitle: L10n.string(subtitle)))
            }
        )
    }
}
