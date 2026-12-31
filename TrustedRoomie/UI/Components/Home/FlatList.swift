//
//  FlatList.swift
//  TrustedRoomie
//
//  Piezas compartidas por Inicio, Pagos, Agenda y Roomies.
//

import SwiftUI

extension View {
    /// Fila de una lista plana: sin tarjeta y con un divisor debajo.
    func flatRow(verticalPadding: CGFloat = 12) -> some View {
        padding(.vertical, verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color.roomie.line).frame(height: 1)
            }
    }
}

/// Pestañas de sección subrayadas, con contador opcional.
struct UnderlineTabs<Tab: Hashable & Identifiable>: View {
    let tabs: [Tab]
    @Binding var selection: Tab
    let label: (Tab) -> String
    /// Una debajo de otra si no caben en una línea, en lugar de partir las palabras.
    var stacksIfNeeded = false
    let count: (Tab) -> Int

    var body: some View {
        Group {
            if stacksIfNeeded {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 24) { buttons }
                    VStack(alignment: .leading, spacing: 0) { buttons }
                }
            } else {
                HStack(spacing: 24) { buttons }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.roomie.line).frame(height: 1)
        }
    }

    private var buttons: some View {
        ForEach(tabs) { tab in
            let isSelected = tab == selection
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { selection = tab }
            } label: {
                HStack(spacing: 6) {
                    Text(label(tab))
                        .roomieFont(.bodyStrong)
                        .foregroundStyle(isSelected ? Color.roomie.ink : Color.roomie.mute)

                    if count(tab) > 0 {
                        Text(count(tab), format: .number)
                            .roomieFont(.captionStrong)
                            .foregroundStyle(isSelected ? Color.roomie.onPineContainer : Color.roomie.mute)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 1)
                            .background(isSelected ? Color.roomie.pineContainer : Color.roomie.sand, in: .capsule)
                    }
                }
                .frame(minHeight: 44)
                .overlay(alignment: .bottom) {
                    if isSelected {
                        Capsule().fill(Color.roomie.pine).frame(height: 2)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

/// Filtros de una lista, en una sola línea.
struct FilterChips<Filter: Hashable>: View {
    let filters: [Filter]
    @Binding var selection: Filter
    let label: (Filter) -> LocalizedStringKey

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
                ForEach(filters, id: \.self) { filter in
                    let isSelected = filter == selection
                    Button { selection = filter } label: {
                        Text(label(filter))
                            .roomieFont(.captionStrong)
                            .foregroundStyle(isSelected ? Color.roomie.onPineContainer : Color.roomie.mute)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isSelected ? Color.roomie.pineContainer : .clear, in: .capsule)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

/// Sección sin tarjeta: divisor, título y contenido.
struct FlatSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle().fill(Color.roomie.line).frame(height: 1)
            Text(title)
                .roomieFont(.heading)
                .foregroundStyle(Color.roomie.ink)
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

#Preview {
    @Previewable @State var section = PaymentsDestination.services
    VStack(spacing: 0) {
        UnderlineTabs(tabs: PaymentsDestination.allCases, selection: $section, label: \.label) { $0.rawValue }
        Text(verbatim: "Fila").flatRow()
    }
    .padding()
    .bg()
}
