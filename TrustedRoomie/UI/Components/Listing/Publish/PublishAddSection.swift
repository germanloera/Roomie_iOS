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
    public var onItemsChanged: ((Int, [String]) -> Void)?

    @State private var items: [String] = []

    /// Inicializador con Binding directo (patrón estándar de SwiftUI).
    public init(
        title: String = "",
        placeHolder: String = "",
        items: [String] = [],
        onItemsChanged: ((Int, [String]) -> Void)? = nil
    ) {
        self.title = title
        self.placeHolder = placeHolder
        self.items = items
        self.onItemsChanged = onItemsChanged
    }

 
    private func addEmpty(item: String) {
        self.items.append(item)
    }
    
    private func updateItem(at index: Int, with value: String) {
        items[index] = value
        if let onChanged = self.onItemsChanged {
            onChanged(index, items)
        }
    }
    
    private func removeItem(at index: Int) {
        items.remove(at: index)
        if let onChanged = self.onItemsChanged {
            onChanged(index, items)
        }
    }
    
    public var body: some View {
        BaseListingCardSection(
            label: title,
            rightItem: {
                PublishAdd {
                    addEmpty(item : "")
                }
            }
        ) {
            if !items.isEmpty {
                VStack(spacing: 8) {
                    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                        PublishAddText(
                            text: item,
                            onTextChanged: { newText in
                                updateItem(at: index, with: newText)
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
                    .font(.dmSans(.regular, size: 14))
                    .lineSpacing(20 - 14)
                    .foregroundStyle(Color.roomie.mute)
            }
        }
    }
}

