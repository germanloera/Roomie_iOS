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
    @State private var isAdding = false

  /*  public init(initialDestination: PlannerDestination = .tasks) {
        self._selectedDestination = State(initialValue: initialDestination)
    }*/

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeTabHeader(
                id: id,
                addLabel: selectedDestination == .tasks ? "planner.tasks.add" : "planner.events.add",
                onAdd: vm.house.propertyId == nil ? nil : { isAdding = true }
            )

            UnderlineTabs(tabs: PlannerDestination.allCases, selection: $selectedDestination, label: \.label) { section in
                section == .tasks ? vm.house.tasks.count : vm.house.events.count
            }

            // Contenedor de contenido según destino seleccionado
            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 0) {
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
            // Cada pestaña empieza arriba.
            .id(selectedDestination)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .refreshable {
                // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                await Task { await load() }.value
            }
        }
        // Con la hoja abierta, el aviso lo muestra ella.
        .errorAlert(isAdding ? .constant(nil) : $vm.errorMessage)
        .roomieSheet(isPresented: $isAdding, detents: [.medium, .large]) {
            ScrollView { addForm.padding(24) }
                .errorAlert($vm.errorMessage)
        }
        .onAppear { Task { await load() } }
    }

    @ViewBuilder
    private var addForm: some View {
        switch selectedDestination {
        case .tasks:
            AddTaskItem(occupants: vm.house.occupants, isSaving: vm.isSaving) { title, assigneeId in
                await closing { await vm.addTask(title: title, assigneeId: assigneeId) }
            }
        case .events:
            AddEventItem(isSaving: vm.isSaving) { title, date in
                await closing { await vm.addEvent(title: title, date: date) }
            }
        }
    }

    private func closing(_ add: () async -> Bool) async -> Bool {
        guard await add() else { return false }
        isAdding = false
        return true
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
