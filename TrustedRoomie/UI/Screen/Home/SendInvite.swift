//
//  SendInvite.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Pantalla para enviar una invitación a un inquilino a unirse a un departamento.
/// Equivalente en SwiftUI al composable `SendInvite` de Jetpack Compose (`ui.screen.home`).
@MainActor
public struct SendInvite: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    @State private var vm: SendInviteViewModel
    @State private var isVisible = false

    private let name: String
    private let listing: ListingWithProperty

    public init(chat: ChatSummary, listing: ListingWithProperty) {
        name = chat.otherName
        self.listing = listing
        _vm = State(initialValue: SendInviteViewModel(chatId: chat.chatId, listingPrice: listing.price))
    }

    public var body: some View {
        VStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    // Tarjeta de información del inquilino
                    BaseCard {
                        HStack(alignment: .center, spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(Color.roomie.warn)
                                    .frame(width: 30, height: 30)

                                Text(name.initials())
                                    .font(.dmSans(.semiBold, size: 11.4))
                                    .lineSpacing(17.1 - 11.4)
                                    .foregroundStyle(Color.roomie.messageText)
                            }
                            .frame(width: 30, height: 30)

                            VStack(alignment: .leading, spacing: 0) {
                                Text(name)
                                    .font(.dmSans(.semiBold, size: 14))
                                    .lineSpacing(20 - 14)
                                    .foregroundStyle(Color.roomie.ink)

                                Text("roomies.chip.tenant")
                                    .font(.dmSans(.regular, size: 12))
                                    .lineSpacing(16 - 12)
                                    .foregroundStyle(Color.roomie.mute)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Tarjeta de la publicación asociada
                    ExploreListingCard(item: listing.cardItem, hideAvailability: true) {
                        router?.navigate(to: HomeRoute.ListingDetails(id: listing.id.orEmpty, listing: listing))
                    }

                    // Acuerdos
                    DatePicker(
                        "roomies.invite.entry_date",
                        selection: $vm.moveInDate,
                        in: Calendar.current.startOfDay(for: .now)...,
                        displayedComponents: .date
                    )
                    .font(.dmSans(.semiBold, size: 12))
                    .foregroundStyle(Color.roomie.mute)
                    .tint(Color.roomie.pine)

                    InputWithLabel(label: "invitation.monthly_price", text: $vm.monthlyPrice, format: .currency())
                    InputWithLabel(label: "invitation.deposit", text: $vm.deposit, format: .currency())
                    InputWithLabel(
                        label: "invitation.minimum_stay",
                        text: $vm.minimumStayMonths,
                        format: .number(allowDecimals: false)
                    )
                    InputWithLabel(
                        label: "invitation.payment_day_range",
                        text: $vm.paymentDueDay,
                        format: .number(allowDecimals: false)
                    )

                    // Campo mensaje de bienvenida
                    InputWithLabel(
                        label: "roomies.invite.welcome_message",
                        lines: 5,
                        text: $vm.welcomeMessage
                    )

                    // Mensaje informativo con escudo
                    HStack(alignment: .top, spacing: 8) {
                        Image("shield_check")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .foregroundStyle(Color.roomie.pine)
                            .padding(1)

                        Text(
                            "roomies.invite.disclaimer"
                        )
                        .font(.dmSans(.regular, size: 12))
                        .lineSpacing(16 - 12)
                        .foregroundStyle(Color.roomie.pine)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.roomie.inviteNoticeBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.roomie.cardGlass, lineWidth: 1)
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)

            SendInviteBottomBar(onSendTap: send)
                .formSubmitState(isEnabled: vm.canSend, isSubmitting: vm.isSending)
        }
        .errorAlert($vm.errorMessage)
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
    }

    private func send() {
        Task {
            // Si el usuario ya salió mientras se enviaba, no se cierra otra pantalla por error.
            if await vm.send(), isVisible { router?.back() }
        }
    }
}

#Preview {
    SendInvite(
        chat: ChatSummary(chatId: "c", otherUserId: "u", otherName: "Diego Fernández", unreadCount: 0),
        listing: ListingWithProperty(id: "l", name: "Cuarto luminoso", zone: "Roma Norte", price: 6500)
    )
    .environment(NavigationRouter())
}
