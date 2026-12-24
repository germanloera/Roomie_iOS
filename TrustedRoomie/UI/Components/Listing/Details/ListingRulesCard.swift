//
//  ListingRulesCard.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/10/26.
//

import SwiftUI

/// Tarjeta que muestra la lista de reglas de convivencia del lugar.
/// Equivalente en SwiftUI al composable `ListingRulesCard` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingRulesCard: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    @ObservedObject private var vm = ListingViewModel()

    public var label: String
  

    public init(
        vm :ListingViewModel,
        label: String = L10n.string("listing.rules.title"),
    ) {
        self.vm = vm
        self.label = label
    }

    public var body: some View {
        if vm.rules.isEmpty {
            EmptyView()
        }else{
            BaseListingCardSection(label: label) {
                VStack(spacing: 0) {
                    ForEach(Array(vm.rules.enumerated()), id: \.offset) { _, rule in
                        ListingRuleItem(item: rule.ruleText)
                    }
                }
            }
        }
    }
}

/// Elemento individual que representa una regla con icono de verificación y texto descriptivo.
/// Equivalente en SwiftUI al composable `ListingRuleItem` de Jetpack Compose (`ui.components.listing.details`).
public struct ListingRuleItem: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var item: String

    public init(item: String = "") {
        self.item = item
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                Image("outline_check_24")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .padding(1)
                    .frame(width: 16, height: 16)
                    .foregroundStyle(Color.roomie.mute)

                Text(item)
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public typealias ListingRulesCardSeccion = ListingRulesCard
public typealias ListingRulesCardSection = ListingRulesCard

