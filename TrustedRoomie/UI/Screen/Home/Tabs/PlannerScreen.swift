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

    /// La guarda `HomeTabs`, para que Inicio pueda elegirla aunque esta pestaña ya se haya abierto.
    @Binding private var selectedDestination: PlannerDestination

    public init(id: Int = -1, section: Binding<PlannerDestination>) {
        self.id = id
        _selectedDestination = section
    }

    @Environment(UserSessionManager.self) private var sessionManager: UserSessionManager?
    @State private var vm = AgendaViewModel()
    @State private var isAdding = false
    @State private var isConfirming = false
    @State private var deletion: Deletion?

    /// Lo que se borrará si se confirma.
    private enum Deletion {
        case task(HouseTask)
        case event(Event)

        var title: String {
            switch self {
            case .task(let task): task.title
            case .event(let event): event.title
            }
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HomeTabHeader(
                id: id,
                addLabel: selectedDestination == .tasks ? "planner.tasks.add" : "planner.events.add",
                onAdd: vm.house.propertyId == nil ? nil : { isAdding = true }
            )

            UnderlineTabs(tabs: PlannerDestination.allCases, selection: $selectedDestination, label: \.label) { section in
                section == .tasks ? vm.house.tasks.count { !$0.done } : vm.house.events.count
            }

            // Fuera de la lista: al recargar, el aviso queda a la vista y los datos también.
            if vm.loadFailed {
                LoadErrorNotice(spacing: 8) { await load() }
                    .padding(.vertical, 8)
            }

            // Contenedor de contenido según destino seleccionado
            ScrollView(.vertical) {
                Group {
                    if vm.house.propertyId != nil {
                        switch selectedDestination {
                        case .tasks: PlannerTasks(vm: vm) { confirm(.task($0)) }
                        case .events: PlannerEventTab(house: vm.house) { confirm(.event($0)) }
                        }
                    } else if vm.hasLoaded {
                        Text("roomies.empty")
                            .roomieFont(.body)
                            .foregroundStyle(Color.roomie.mute)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else if !vm.loadFailed {
                        DashboardSkeleton(loadingText: L10n.string("home.loading"))
                    }
                }
                .padding(.top, 10)
            }
            .scrollIndicators(.hidden)
            // Cada pestaña empieza arriba.
            .id(selectedDestination)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .refreshable {
                // Tarea propia: SwiftUI puede cancelar la de `refreshable` al redibujar la lista.
                await Task { await load() }.value
            }
            // Al borrar; al agregar, lo muestra el botón de la hoja.
            .formSubmitState(isEnabled: !isDeleting, isSubmitting: isDeleting)
            .alert(deletionTitle, isPresented: $isConfirming, presenting: deletion) { deletion in
                Button("common.cancel", role: .cancel) {}
                Button("common.delete", role: .destructive) { delete(deletion) }
            } message: { deletion in
                Text(L10n.Planner.deleteMessage(deletion.title))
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
            AddEventItem(isSaving: vm.isSaving) { title, date, time in
                await closing { await vm.addEvent(title: title, date: date, time: time) }
            }
        }
    }

    private var isDeleting: Bool { vm.isSaving && !isAdding }

    private var deletionTitle: LocalizedStringKey {
        if case .event = deletion { "planner.events.delete" } else { "planner.tasks.delete" }
    }

    private func confirm(_ deletion: Deletion) {
        self.deletion = deletion
        isConfirming = true
    }

    private func delete(_ deletion: Deletion) {
        Task {
            switch deletion {
            case .task(let task): await vm.delete(task)
            case .event(let event): await vm.delete(event)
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

        PlannerScreen(section: .constant(.tasks))
            .environment(NavigationRouter())
    }
}
