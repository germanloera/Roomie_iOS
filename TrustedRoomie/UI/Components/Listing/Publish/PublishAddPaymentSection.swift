//
//  PublishAddPaymentSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección en tarjeta para agregar múltiples conceptos de pago (concepto + monto) con botón "+ Agregar" en la cabecera.
/// Equivalente en SwiftUI al composable `PublishAddPaymentSection` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishAddPaymentSection: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?
    
    @State private var services: [ListingSharedService]

    public var title: String
    public var placeHolder: String
    public var onItemsChanged: (([ListingSharedService]) -> Void)?

    /// Inicializador con Binding directo (patrón estándar de SwiftUI).
    public init(
        title: String = "",
        placeHolder: String = "",
    items: [ListingSharedService],
        onItemsChanged: (([ListingSharedService]) -> Void)? = nil
    ) {
        self.title = title
        self.placeHolder = placeHolder
        // Cada fila necesita un id propio: al quitar una, las demás conservan su texto.
        self._services = State(initialValue: items.map { $0.id == nil ? $0.copy(id: UUID().uuidString) : $0 })
        self.onItemsChanged = onItemsChanged
    }

 
 
    private var availableSuggestions: [String] {
        let used = Set(services.map { ListingSuggestions.key($0.name) })
        return ListingSuggestions.services.filter { !used.contains(ListingSuggestions.key($0)) }
    }

    private func addItem(name: String = "") {
        services.append(ListingSharedService(id: UUID().uuidString, name: name))
        onItemsChanged?(services)
    }
    
    private func updateItem(at index: Int, with value: ListingSharedService) {
        services[index] = value
        if let itemsChanged = self.onItemsChanged{
            itemsChanged(services)
        }
    }
    private func removeItem(at index: Int) {
        services.remove(at: index)
        if let itemsChanged = self.onItemsChanged{
            itemsChanged(services)
        }
    }
    
    
  

    public var body: some View {
        BaseListingCardSection(
            label: title,
            rightItem: {
                PublishAdd {
                    addItem()
                }
            }
        ) {
            WrappingHStack(verticalSpacing: 0) {
                ForEach(availableSuggestions, id: \.self) { suggestion in
                    Button { addItem(name: suggestion) } label: {
                        Label(suggestion, systemImage: "plus")
                            .labelStyle(.titleAndIcon)
                            .roomieFont(.caption)
                            .foregroundStyle(Color.roomie.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .frame(minHeight: 32)
                            .background(Color.roomie.buttonGlass, in: .capsule)
                            .overlay { Capsule().stroke(Color.roomie.inputBorder) }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            if !services.isEmpty {
                VStack(spacing: 10) {
                    ForEach(Array(services.enumerated()), id: \.element.id) { index, item in
                        PublishAddMultipleText(
                            service: item,
                            onTextChanged: { changedItem in
                               
                                updateItem(at: index, with: changedItem)
                            },
                            onAmountChanged: { changedItem in
                                updateItem(at: index, with: changedItem)
                            },
                            onTap: {
                                removeItem(at: index)
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity)
                
                
            } else {
                Text(placeHolder)
                    .roomieFont(.body)
                    .foregroundStyle(Color.roomie.mute)
            }
        }
    }
}

