import SwiftUI
import SwiftData

struct TasksView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var allTasks: [TaskItem]

    @State private var areaFilter = "all"
    @State private var editingTask: TaskItem?
    @State private var showNewTask = false

    private var filtered: [TaskItem] {
        allTasks.filter { task in
            task.status != "archived" && (areaFilter == "all" || task.area == areaFilter)
        }
    }

    private func group(_ status: String) -> [TaskItem] {
        filtered.filter { $0.status == status }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Tarefas")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)

                Picker("Área", selection: $areaFilter) {
                    Text("Trabalho").tag("work")
                    Text("Pessoal").tag("personal")
                    Text("Todas").tag("all")
                }
                .pickerStyle(.segmented)

                taskSection("Em Foco", tasks: group("doing"))
                taskSection("A Fazer", tasks: group("todo"))
                taskSection("Inbox", tasks: group("inbox"))
                taskSection("Concluídas", tasks: group("done"))
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Tarefas")
        .overlay(alignment: .bottomTrailing) {
            Button {
                showNewTask = true
            } label: {
                Image(systemName: "plus")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Paper.accent, in: Circle())
                    .shadow(color: .black.opacity(0.18), radius: 5, y: 2)
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .sheet(item: $editingTask) { task in
            TaskFormSheet(task: task)
        }
        .sheet(isPresented: $showNewTask) {
            TaskFormSheet(task: nil)
        }
        .animation(.spring(duration: 0.3), value: filtered.map(\.status))
    }

    @ViewBuilder
    private func taskSection(_ title: String, tasks: [TaskItem]) -> some View {
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.paperTitle2)
                    .foregroundStyle(Paper.ink)
                ForEach(tasks) { task in
                    TaskRowView(task: task)
                        .paperCard()
                        .onTapGesture { editingTask = task }
                        .contextMenu {
                            Button("Em foco") { setStatus(task, "doing") }
                            Button("A fazer") { setStatus(task, "todo") }
                            Button("Concluída") { setStatus(task, "done") }
                            Divider()
                            Button("Excluir", role: .destructive) { context.delete(task) }
                        }
                        #if os(iOS)
                        .swipeActionsCompat(task: task, context: context)
                        #endif
                }
            }
        }
    }

    private func setStatus(_ task: TaskItem, _ status: String) {
        withAnimation {
            task.status = status
            task.updatedAt = Date()
        }
    }
}

#if os(iOS)
// Em ScrollView não há swipeActions nativos; aproximamos com gesto de arrastar.
extension View {
    func swipeActionsCompat(task: TaskItem, context: ModelContext) -> some View {
        self.gesture(
            DragGesture(minimumDistance: 40)
                .onEnded { value in
                    if value.translation.width < -60 {
                        withAnimation { context.delete(task) }
                    } else if value.translation.width > 60 {
                        withAnimation { task.toggleDone() }
                    }
                }
        )
    }
}
#endif

// MARK: - Formulário de tarefa (criação e edição)

struct TaskFormSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let task: TaskItem?

    @State private var title = ""
    @State private var area = "work"
    @State private var status = "todo"
    @State private var priority = "none"
    @State private var project = ""
    @State private var hasDue = false
    @State private var dueAt = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section("Tarefa") {
                    TextField("Título", text: $title)
                    Picker("Área", selection: $area) {
                        Text("Trabalho").tag("work")
                        Text("Pessoal").tag("personal")
                    }
                    Picker("Status", selection: $status) {
                        Text("Inbox").tag("inbox")
                        Text("A fazer").tag("todo")
                        Text("Em foco").tag("doing")
                        Text("Concluída").tag("done")
                    }
                    Picker("Prioridade", selection: $priority) {
                        Text("Sem prioridade").tag("none")
                        Text("Baixa").tag("low")
                        Text("Média").tag("medium")
                        Text("Alta").tag("high")
                    }
                    TextField("Projeto (opcional)", text: $project)
                }
                Section("Prazo") {
                    Toggle("Tem prazo", isOn: $hasDue)
                    if hasDue {
                        DatePicker("Vence em", selection: $dueAt, displayedComponents: [.date])
                    }
                }
                if task != nil {
                    Section {
                        Button("Excluir tarefa", role: .destructive) {
                            if let task { context.delete(task) }
                            dismiss()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(task == nil ? "Nova tarefa" : "Editar tarefa")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .onAppear(perform: load)
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 420)
        #endif
    }

    private func load() {
        guard let task else { return }
        title = task.title
        area = task.area
        status = task.status
        priority = task.priority ?? "none"
        project = task.project ?? ""
        hasDue = task.dueAt != nil
        dueAt = task.dueAt ?? Date()
    }

    private func save() {
        let cleanPriority = priority == "none" ? nil : priority
        let cleanProject = project.trimmingCharacters(in: .whitespaces).isEmpty ? nil : project
        if let task {
            task.title = title
            task.area = area
            task.status = status
            task.priority = cleanPriority
            task.project = cleanProject
            task.dueAt = hasDue ? dueAt : nil
            task.updatedAt = Date()
        } else {
            let new = TaskItem(title: title, area: area, status: status,
                               priority: cleanPriority, project: cleanProject,
                               dueAt: hasDue ? dueAt : nil)
            context.insert(new)
        }
        dismiss()
    }
}
