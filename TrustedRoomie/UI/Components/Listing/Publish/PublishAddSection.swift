//
//  PublishAddSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección en tarjeta para agregar múltiples elementos de texto con botón "+ Agregar" en la cabecera.
/// Equivalente en SwiftUI al composable `PublishAddSection` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishAddSection: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var title: String
    public var placeHolder: String
    public var onItemsChanged: (([ListingRule]) -> Void)?

    @Binding private var items: [ListingRule]

    /// Inicializador con Binding directo (patrón estándar de SwiftUI).
    public init(
        title: String = "",
        placeHolder: String = "",
        items: Binding<[ListingRule]>,
        onItemsChanged: (([ListingRule]) -> Void)? = nil
    ) {
        self.title = title
        self.placeHolder = placeHolder
        self._items = items
        self.onItemsChanged = onItemsChanged
    }

 
    private func addEmpty(item: ListingRule) {
        items.append(item)
    }
    
    private func updateItem(at index: Int, with value: ListingRule) {
        items[index] = value
    }
    
/*
    private var currentItems: [String] {
        isExternalBinding ? bindingItems : internalItems
    }

   

    private func updateItem(at index: Int, with value: String) {
        if isExternalBinding {
            guard index < bindingItems.count else { return }
            bindingItems[index] = value
            onItemsChanged?(bindingItems)
        } else {
            guard index < internalItems.count else { return }
            internalItems[index] = value
            onItemsChanged?(internalItems)
        }
    }

    private func removeItem(at index: Int) {
        if isExternalBinding {
            guard index < bindingItems.count else { return }
            bindingItems.remove(at: index)
            onItemsChanged?(bindingItems)
        } else {
            guard index < internalItems.count else { return }
            internalItems.remove(at: index)
            onItemsChanged?(internalItems)
        }
    } */

    public var body: some View {
        BaseListingCardSection(
            label: title,
            rightItem: {
                PublishAdd {
                    addEmpty(item : ListingRule(displayOrder: items.count+1))
                }
            }
        ) {
            if !items.isEmpty {
                VStack(spacing: 8) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        PublishAddText(
                            text: item.ruleText,
                            onTextChanged: { newText in
                             ///   item.ruleText = newText
                               
                             
                                
                                updateItem(at: index, with: newText)
                            },
                            onTap: {
                               // removeItem(at: index)
                            }
                        )
                    }
                }
                .frame(maxWidth: .infinity)
            } else {
                Text(placeHolder)
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
            }
        }
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        VStack(spacing: 20) {
            PublishAddSection(
                title: "Reglas de la casa",
                placeHolder: "Agrega las reglas que consideres necesarias...",
                initialItems: ["No fumar", "Mascotas permitidas con depósito"]
            )

            PublishAddSection(
                title: "Servicios incluidos",
                placeHolder: "Ningún servicio agregado aún"
            )
        }
        .padding()
    }
}
