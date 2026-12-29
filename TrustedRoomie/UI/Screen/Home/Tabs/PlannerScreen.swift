//
//  PlannerScreen.swift
//  TrustedRoomie
//
//  Created by German Loera on 11/18/26.
//

import SwiftUI

/// Destinos o subpestañas de navegación en la pantalla de Agenda / Planificador.
public enum PlannerDestination: Int, CaseIterable, Identifiable, Sendable {
    case tasks = 0
    case events = 1

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .tasks: return L10n.string("planner.tab.tasks")
        case .events: return L10n.string("planner.tab.events")
        }
    }
}

/// Pantalla principal de Agenda con selector superior de pestañas tipo píldora (Tareas / Eventos) y vistas correspondientes.
/// Equivalente en SwiftUI al composable `PlannerScreen` de Jetpack Compose (`ui.screen.home.tabs`).
@MainActor
public struct PlannerScreen: View {
    @Environment(NavigationRouter.self) private var router: NavigationRouter?

    public var id: Int = -1

    public init(id: Int = -1) {
        self.id = id
    }


    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @State private var vm = AgendaViewModel()
    @State private var selectedDestination: PlannerDestination = .tasks

  /*  public init(initialDestination: PlannerDestination = .tasks) {
        self._selectedDestination = State(initialValue: initialDestination)
    }*/

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeTabHeader(id: id)
            HStack(spacing: 0) {
                ForEach(PlannerDestination.allCases) { destination in
                    let isSelected = selectedDestination == destination

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedDestination = destination
                        }
                    } label: {
                        Text(destination.label)
                            .roomieFont(.bodyStrong)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .foregroundStyle(isSelected ? Color.white : Color.roomie.pine)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                            .background(
                                isSelected
                                    ? RoundedRectangle(cornerRadius: 100, style: .continuous)
                                        .fill(Color.roomie.pineFill)
                                    : nil
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 100, style: .continuous)
                    .fill(Color.roomie.sand)
            )
            .padding(.vertical, 10)

            // Contenedor de contenido según destino seleccionado
            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if vm.loadFailed {
                        Text("common.load_error")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.destructive)
                        BaseSimpleButton(text: "common.retry") { Task { await load() } }
                    }

                    if vm.house.propertyId != nil {
                        switch selectedDestination {
                        case .tasks: PlannerTasks(vm: vm)
                        case .events: PlannerEventTab(vm: vm)
                        }
                    } else if vm.hasLoaded {
                        Text("roomies.empty")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                    } else if !vm.loadFailed {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    }
                }
                .padding(.top, 10)
                .padding(.bottom, 20)
            }
            // Cada pestaña empieza arriba, donde está su formulario.
            .id(selectedDestination)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .refreshable {
                // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                await Task { await load() }.value
            }
        }
        .errorAlert($vm.errorMessage)
        .onAppear { Task { await load() } }
    }

    private func load() async {
        await vm.load(userId: sessionManager?.userId)
    }
}

#Preview {
    ZStack {
        RoomiePalette.ScreenBgBrush
            .ignoresSafeArea()

        PlannerScreen()
            .environment(NavigationRouter())
    }
}
