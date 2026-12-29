//
//  PublishAddSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sección en tarjeta para agregar múltiples elementos de texto con botón "+ Agregar" en la cabecera.
/// Equivalente en SwiftUI al composable `PublishAddSection` de Jetpack Compose (`ui.components.listing.publish`).
public struct PublishAddSection<Item>: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var title: String
    public var placeHolder: String
    public var items: [Item]
    public var itemText: (Item) -> String
    public var onAdd: (() -> Void)?
    public var onUpdate: ((Int, Item, String) -> Void)?
    public var onRemove: ((Int, Item) -> Void)?
    /// Textos que se agregan con un toque.
    public var suggestions: [String] = []
    public var onAddSuggestion: ((String) -> Void)?

    private let usesInternalState: Bool
    private var onItemsChanged: ((Int, [Item]) -> Void)?
    private var itemFromText: ((String) -> Item)?
    @State private var internalItems: [Item]

    /// Inicializador genérico para arreglos de cualquier tipo de dato.
    public init(
        title: String = "",
        placeHolder: String = "",
        items: [Item] = [],
        itemText: @escaping (Item) -> String,
        onAdd: (() -> Void)? = nil,
        onUpdate: ((Int, Item, String) -> Void)? = nil,
        onRemove: ((Int, Item) -> Void)? = nil,
        suggestions: [String] = [],
        onAddSuggestion: ((String) -> Void)? = nil
    ) {
        self.suggestions = suggestions
        self.onAddSuggestion = onAddSuggestion
        self.title = title
        self.placeHolder = placeHolder
        self.items = items
        self.itemText = itemText
        self.onAdd = onAdd
        self.onUpdate = onUpdate
        self.onRemove = onRemove
        self.usesInternalState = false
        self.onItemsChanged = nil
        self.itemFromText = nil
        self._internalItems = State(initialValue: [])
    }

    fileprivate init(
        title: String,
        placeHolder: String,
        items: [Item],
        usesInternalState: Bool,
        itemText: @escaping (Item) -> String,
        itemFromText: @escaping (String) -> Item,
        onItemsChanged: ((Int, [Item]) -> Void)?,
        onAdd: (() -> Void)?,
        onUpdate: ((Int, Item, String) -> Void)?,
        onRemove: ((Int, Item) -> Void)?
    ) {
        self.title = title
        self.placeHolder = placeHolder
        self.items = items
        self.itemText = itemText
        self.onAdd = onAdd
        self.onUpdate = onUpdate
        self.onRemove = onRemove
        self.usesInternalState = usesInternalState
        self.onItemsChanged = onItemsChanged
        self.itemFromText = itemFromText
        self._internalItems = State(initialValue: usesInternalState ? items : [])
    }

    private var displayedItems: [Item] {
        usesInternalState ? internalItems : items
    }

    private var availableSuggestions: [String] {
        let used = Set(displayedItems.map { itemText($0).trimmingCharacters(in: .whitespaces).lowercased() })
        return suggestions.filter { !used.contains($0.lowercased()) }
    }

    private func addItem() {
        if usesInternalState, let makeItem = itemFromText {
            internalItems.append(makeItem(""))
        }
        onAdd?()
    }

    private func updateItem(at index: Int, item: Item, with newText: String) {
        if usesInternalState, let makeItem = itemFromText, internalItems.indices.contains(index) {
            internalItems[index] = makeItem(newText)
            onItemsChanged?(index, internalItems)
        }
        onUpdate?(index, item, newText)
    }

    private func removeItem(at index: Int, item: Item) {
        if usesInternalState, internalItems.indices.contains(index) {
            internalItems.remove(at: index)
            onItemsChanged?(index, internalItems)
        }
        onRemove?(index, item)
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
            if !displayedItems.isEmpty {
                VStack(spacing: 8) {
                    ForEach(Array(displayedItems.enumerated()), id: \.offset) { index, item in
                        PublishAddText(
                            text: Binding(
                                get: {
                                    displayedItems.indices.contains(index)
                                        ? itemText(displayedItems[index])
                                        : itemText(item)
                                },
                                set: { newText in
                                    updateItem(at: index, item: item, with: newText)
                                }
                            ),
                            onTap: {
                                removeItem(at: index, item: item)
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

            if !availableSuggestions.isEmpty {
                WrappingHStack {
                    ForEach(availableSuggestions, id: \.self) { suggestion in
                        Button { onAddSuggestion?(suggestion) } label: {
                            Label(suggestion, systemImage: "plus")
                                .labelStyle(.titleAndIcon)
                                .roomieFont(.caption)
                                .foregroundStyle(Color.roomie.ink)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 36)
                                .background(Color.roomie.buttonGlass, in: .capsule)
                                .overlay { Capsule().stroke(Color.roomie.line) }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

public extension PublishAddSection where Item == String {
    /// Inicializador de compatibilidad para arreglos de `String`.
    init(
        title: String = "",
        placeHolder: String = "",
        items: [String] = [],
        onItemsChanged: ((Int, [String]) -> Void)? = nil,
        onAdd: (() -> Void)? = nil,
        onUpdate: ((Int, String, String) -> Void)? = nil,
        onRemove: ((Int, String) -> Void)? = nil
    ) {
        self.init(
            title: title,
            placeHolder: placeHolder,
            items: items,
            usesInternalState: onAdd == nil,
            itemText: { $0 },
            itemFromText: { $0 },
            onItemsChanged: onItemsChanged,
            onAdd: onAdd,
            onUpdate: onUpdate,
            onRemove: onRemove
        )
    }
}
