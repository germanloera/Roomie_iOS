//
//  InvitationScreen.swift
//  TrustedRoomie
//

import SwiftUI

/// Acuerdos de una invitación. Quien la recibió puede aceptarla o rechazarla; quien la envió, cancelarla.
@MainActor
public struct InvitationScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @State private var vm: InvitationViewModel
    @State private var isConfirming = false

    public init(id: String) {
        _vm = State(initialValue: InvitationViewModel(id: id))
    }

    public var body: some View {
        VStack(spacing: 0) {
            if let invitation = vm.invitation {
                ScrollView {
                    details(invitation)
                        .padding(.vertical, 10)
                }
                .scrollIndicators(.hidden)

                if vm.canRespond { answerButtons }
                if vm.canCancel { cancelButton }
            } else if vm.loadFailed {
                message("invitation.error.load")
                Button("common.retry") { Task { await vm.load() } }
                    .tint(Color.roomie.pine)
            } else if vm.hasLoaded {
                message("invitation.error.not_found")
            } else {
                ProgressView().padding(.top, 80)
            }
        }
        .header(title: L10n.string("invitation.title"))
        .errorAlert($vm.errorMessage)
        .task { await vm.load() }
    }

    private func details(_ invitation: Invitation) -> some View {
        let person = (vm.isRecipient ? invitation.titular : invitation.users)?.displayName ?? ""
        let currency = vm.listing?.currency

        return VStack(alignment: .leading, spacing: 10) {
            if vm.isRecipient {
                BaseGreenCard(padding: 20) {
                    Chip(text: LocalizedText(verbatim: invitation.status.label))
                    Text(L10n.Roomies.invitedBy(person))
                        .roomieFont(.title)
                        .foregroundStyle(.white)
                        .padding(.top, 12)
                }
            } else {
                RoomieListItem(
                    initial: person.initials(),
                    name: person,
                    sinceDate: L10n.string("roomies.chip.tenant"),
                    chipText: invitation.status.label
                )
            }

            if let listing = vm.listing {
                ExploreListingCard(item: listing.cardItem, hideAvailability: true) {
                    router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
                }
            }

            if !invitation.welcomeMessage.isEmpty {
                let author = invitation.titular?.displayName ?? ""
                BaseCard {
                    HStack(alignment: .top, spacing: 12) {
                        InitialsAvatar(initials: author.initials())
                        VStack(alignment: .leading, spacing: 4) {
                            Text(author)
                                .roomieFont(.captionStrong)
                                .foregroundStyle(Color.roomie.mute)
                            Text(verbatim: invitation.welcomeMessage)
                                .roomieFont(.body)
                                .foregroundStyle(Color.roomie.ink)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            BaseCard {
                VStack(spacing: 10) {
                    term("roomies.invite.entry_date", invitation.proposedMoveInDate.longSQLDate)
                    term("invitation.monthly_price", invitation.agreedMonthlyPrice.currencyText(currency))
                    term("invitation.deposit", invitation.agreedDeposit.currencyText(currency))
                    term("invitation.minimum_stay", "\(invitation.agreedMinimumStayMonths)")
                    term("invitation.payment_day", "\(invitation.agreedPaymentDueDay)")
                }
            }

            if vm.canRespond {
                Label("invitation.notice", image: "shield_check")
                    .roomieFont(.caption)
                    .foregroundStyle(Color.roomie.mute)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.roomie.sand, in: .rect(cornerRadius: 16))
            }
        }
    }

    private func term(_ label: LocalizedStringKey, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .roomieFont(.body)
                .foregroundStyle(Color.roomie.mute)
            Spacer()
            Text(verbatim: value)
                .roomieFont(.bodyStrong)
                .foregroundStyle(Color.roomie.ink)
        }
        .accessibilityElement(children: .combine)
    }

    private var answerButtons: some View {
        VStack(spacing: 0) {
            BottomCTAButton(text: "invitation.accept", iconName: "outline_check_24") { respond(accept: true) }
            BaseSimpleButton(text: "invitation.reject", textColor: Color.roomie.error) { respond(accept: false) }
                .padding(.horizontal, 20)
        }
        .formSubmitState(isEnabled: !vm.isResponding, isSubmitting: vm.isResponding)
    }

    private var cancelButton: some View {
        BaseSimpleButton(text: "invitation.cancel", textColor: Color.roomie.error) { isConfirming = true }
            .formSubmitState(isEnabled: !vm.isResponding, isSubmitting: vm.isResponding)
            .padding(.horizontal, 20)
            .alert("invitation.cancel_title", isPresented: $isConfirming) {
                Button("common.back", role: .cancel) {}
                Button("invitation.cancel", role: .destructive) {
                    Task { if await vm.cancel() { router?.back() } }
                }
            } message: {
                Text("invitation.cancel_message")
            }
    }

    private func respond(accept: Bool) {
        Task {
            // Aceptada: el rol cambió y la raíz ya muestra las pestañas de la casa.
            if await vm.respond(accept: accept) { router?.popToRoot() }
        }
    }

    private func message(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .roomieFont(.body)
            .foregroundStyle(Color.roomie.mute)
            .multilineTextAlignment(.center)
            .padding(.top, 80)
            .padding(.bottom, 12)
    }
}
