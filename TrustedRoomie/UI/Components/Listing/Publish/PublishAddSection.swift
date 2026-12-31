//
//  PublishAddSection.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/13/26.
//

import SwiftUI

/// Sugerencias que se eligen con un toque y, para lo demás, filas de texto libre.
/// Equivalente en SwiftUI al composable `PublishAddSection` de Jetpack Compose (`ui.components.listing.publish`).
struct PublishAddSection: View {
    private struct Row: Identifiable {
        let id = UUID()
        var text = ""
    }

    private let title: LocalizedText
    private let suggestions: [String]
    private let onItemsChanged: ([String]) -> Void

    // Van por separado para que una fila no se vuelva sugerencia mientras se escribe.
    @State private var picked: Set<String>
    @State private var rows: [Row]

    init(title: LocalizedText, suggestions: [String], items: [String], onItemsChanged: @escaping ([String]) -> Void) {
        self.title = title
        self.suggestions = suggestions
        self.onItemsChanged = onItemsChanged
        _picked = State(initialValue: ListingSuggestions.picked(from: items, suggestions: suggestions))
        _rows = State(initialValue: ListingSuggestions.custom(from: items, suggestions: suggestions).map { Row(text: $0) })
    }

    private func notifyChange() {
        onItemsChanged(ListingSuggestions.merge(picked: picked, custom: rows.map(\.text), suggestions: suggestions))
    }

    var body: some View {
        BaseListingCardSection(label: title, rightItem: {
            PublishAdd { rows.append(Row()) }
        }) {
            WrappingHStack(verticalSpacing: 0) {
                ForEach(suggestions, id: \.self) { suggestion in
                    ToggleChip(isSelected: Binding(
                        get: { picked.contains(suggestion) },
                        set: { isPicked in
                            if isPicked { picked.insert(suggestion) } else { picked.remove(suggestion) }
                            notifyChange()
                        }
                    ), text: suggestion)
                }
            }

            ForEach($rows) { $row in
                PublishAddText(
                    text: $row.text,
                    placeHolder: L10n.string("listing.publish.custom_placeholder"),
                    onTextChanged: { _ in notifyChange() },
                    onTap: {
                        rows.removeAll { $0.id == row.id }
                        notifyChange()
                    }
                )
            }
        }
    }
}

#Preview {
    PublishAddSection(
        title: "listing.amenities.title",
        suggestions: ListingSuggestions.amenities,
        items: ["wifi ", "Bicicletero"]
    ) { _ in }
    .padding()
    .bg()
}
