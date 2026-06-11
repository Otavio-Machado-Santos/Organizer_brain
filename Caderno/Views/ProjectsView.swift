import SwiftUI
import SwiftData

// Projetos: cadastre projetos, vincule tarefas e (opcionalmente) um repo do
// GitHub para ver commits e PRs lado a lado com as tasks.
struct ProjectsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Project.createdAt) private var projects: [Project]
    @Query private var tasks: [TaskItem]

    @State private var editingProject: Project?
    @State private var showNewProject = false
    @State private var selectedProject: Project?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Projetos")
                        .font(.paperTitle)
                        .foregroundStyle(Paper.ink)
                    Spacer()
                    Button {
                        showNewProject = true
                    } label: {
                        Label("Novo projeto", systemImage: "plus")
                    }
                }

                if projects.isEmpty {
                    EmptyStateView(
                        icon: "folder",
                        message: "Crie seu primeiro projeto para agrupar tarefas e acompanhar commits do GitHub."
                    )
                } else {
                    ForEach(projects) { project in
                        Button {
                            selectedProject = project
                        } label: {
                            projectRow(project)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Projetos")
        .sheet(isPresented: $showNewProject) {
            ProjectFormView(project: nil)
        }
        .sheet(item: $editingProject) { project in
            ProjectFormView(project: project)
        }
        .sheet(item: $selectedProject) { project in
            ProjectDetailView(project: project) {
                selectedProject = nil
                editingProject = project
            }
        }
    }

    private func projectRow(_ project: Project) -> some View {
        let projectTasks = tasks.filter { $0.project == project.name }
        let open = projectTasks.filter { !$0.isDone && $0.status != "archived" }.count
        let done = projectTasks.filter(\.isDone).count

        return HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: project.color))
                .frame(width: 8, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(project.name)
                    .font(.paperHeadline)
                    .foregroundStyle(Paper.ink)
                HStack(spacing: 8) {
                    AreaBadge(area: project.area)
                    if let repo = project.githubRepo, !repo.isEmpty {
                        Label(repo, systemImage: "arrow.triangle.branch")
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                    }
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(open) abertas")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Paper.accentDark)
                Text("\(done) concluídas")
                    .font(.caption2)
                    .foregroundStyle(Paper.inkSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(Paper.inkSecondary)
        }
        .paperCard()
    }
}

// MARK: - Formulário de projeto

struct ProjectFormView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let project: Project?

    @State private var name = ""
    @State private var area = "work"
    @State private var color = BlockPalette.all[0].hex
    @State private var githubRepo = ""
    @State private var detail = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Projeto") {
                    TextField("Nome", text: $name)
                    Picker("Área", selection: $area) {
                        Text("Trabalho").tag("work")
                        Text("Pessoal").tag("personal")
                    }
                    .pickerStyle(.segmented)
                    Picker("Cor", selection: $color) {
                        ForEach(BlockPalette.all, id: \.hex) { option in
                            HStack {
                                Circle().fill(Color(hex: option.hex)).frame(width: 12, height: 12)
                                Text(option.name)
                            }
                            .tag(option.hex)
                        }
                    }
                }
                Section("GitHub (opcional)") {
                    TextField("owner/repo (ex: Otavio-Machado-Santos/Organizer_brain)", text: $githubRepo)
                        .autocorrectionDisabled()
                    Text("Com um repo vinculado, o projeto mostra seus commits e PRs dos últimos 30 dias.")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }
                Section("Contexto para a IA (opcional)") {
                    TextField("Sobre o que é esse projeto?", text: $detail, axis: .vertical)
                        .lineLimit(2...4)
                    Text("Usado pela IA para classificar tarefas faladas no projeto certo.")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }
                if project != nil {
                    Section {
                        Button("Apagar projeto", role: .destructive) { deleteProject() }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(project == nil ? "Novo projeto" : "Editar projeto")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .onAppear {
            if let project {
                name = project.name
                area = project.area
                color = project.color
                githubRepo = project.githubRepo ?? ""
                detail = project.detail ?? ""
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let repo = githubRepo.trimmingCharacters(in: .whitespaces)
        let about = detail.trimmingCharacters(in: .whitespaces)
        if let project {
            // Renomear projeto: mantém as tarefas juntas.
            if project.name != trimmedName {
                let oldName = project.name
                let descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.project == oldName })
                for task in (try? context.fetch(descriptor)) ?? [] {
                    task.project = trimmedName
                }
            }
            project.name = trimmedName
            project.area = area
            project.color = color
            project.githubRepo = repo.isEmpty ? nil : repo
            project.detail = about.isEmpty ? nil : about
        } else {
            context.insert(Project(
                name: trimmedName, area: area, color: color,
                githubRepo: repo.isEmpty ? nil : repo,
                detail: about.isEmpty ? nil : about
            ))
        }
        try? context.save()
        dismiss()
    }

    private func deleteProject() {
        if let project {
            context.delete(project)
            try? context.save()
        }
        dismiss()
    }
}

// MARK: - Detalhe do projeto

struct ProjectDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var tasks: [TaskItem]

    let project: Project
    var onEdit: () -> Void

    @State private var repoActivity: GitHubService.RepoActivity?
    @State private var repoError: String?
    @State private var newTaskTitle = ""

    private var projectTasks: [TaskItem] {
        tasks.filter { $0.project == project.name && $0.status != "archived" }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    metrics
                    taskSection
                    if project.githubRepo != nil { githubSection }
                }
                .padding(20)
            }
            .background(Paper.background)
            .navigationTitle(project.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Editar") { onEdit() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .task { await loadRepo() }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 520)
        #endif
    }

    private var header: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: project.color))
                .frame(width: 8, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(project.name)
                    .font(.paperTitle2)
                    .foregroundStyle(Paper.ink)
                HStack(spacing: 8) {
                    AreaBadge(area: project.area)
                    if let repo = project.githubRepo {
                        Label(repo, systemImage: "arrow.triangle.branch")
                            .font(.caption)
                            .foregroundStyle(Paper.inkSecondary)
                    }
                }
            }
            Spacer()
        }
    }

    private var metrics: some View {
        let open = projectTasks.filter { !$0.isDone }.count
        let done = projectTasks.filter(\.isDone).count
        let commits = repoActivity?.commits.count
        let merged = repoActivity?.mergedPRs.count

        return HStack(spacing: 12) {
            metricCard("\(open)", "Tasks\nabertas", Paper.accent)
            metricCard("\(done)", "Tasks\nconcluídas", Paper.work)
            if project.githubRepo != nil {
                metricCard(commits.map(String.init) ?? "…", "Commits\n30 dias", Paper.personal)
                metricCard(merged.map(String.init) ?? "…", "PRs merged\n30 dias", Paper.accentDark)
            }
        }
    }

    private func metricCard(_ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title2, design: .serif).weight(.bold))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Paper.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .paperCard()
    }

    private var taskSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tarefas")
                .font(.paperHeadline)
                .foregroundStyle(Paper.ink)

            HStack {
                TextField("Nova tarefa neste projeto…", text: $newTaskTitle)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addTask)
                Button("Adicionar", action: addTask)
                    .disabled(newTaskTitle.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            if projectTasks.isEmpty {
                Text("Nenhuma tarefa ainda.")
                    .font(.caption)
                    .foregroundStyle(Paper.inkSecondary)
            } else {
                ForEach(projectTasks) { task in
                    TaskRowView(task: task)
                }
            }
        }
        .paperCard()
    }

    private var githubSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Atividade no GitHub (30 dias)", systemImage: "arrow.triangle.branch")
                .font(.paperHeadline)
                .foregroundStyle(Paper.ink)

            if let repoError {
                Label(repoError, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(Paper.priorityHigh)
            } else if let activity = repoActivity {
                if activity.commits.isEmpty && activity.mergedPRs.isEmpty && activity.openPRs.isEmpty {
                    Text("Nenhuma atividade sua neste repo no período.")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }
                ForEach(activity.openPRs + activity.mergedPRs) { pr in
                    Link(destination: URL(string: pr.htmlURL)!) {
                        Label {
                            Text(pr.title).lineLimit(1)
                        } icon: {
                            Image(systemName: pr.mergedAt == nil ? "arrow.triangle.pull" : "checkmark.seal")
                        }
                        .font(.callout)
                        .foregroundStyle(Paper.ink)
                    }
                    .buttonStyle(.plain)
                }
                ForEach(activity.commits.prefix(8)) { commit in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(commit.commit.message.components(separatedBy: "\n").first ?? "")
                            .font(.callout)
                            .foregroundStyle(Paper.ink)
                            .lineLimit(1)
                        Text(PTBR.mediumDate(commit.commit.author.date))
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                    }
                }
            } else {
                ProgressView()
            }
        }
        .paperCard()
    }

    private func addTask() {
        let title = newTaskTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        context.insert(TaskItem(title: title, area: project.area, project: project.name))
        try? context.save()
        newTaskTitle = ""
    }

    private func loadRepo() async {
        guard let repo = project.githubRepo, !repo.isEmpty else { return }
        do {
            repoActivity = try await GitHubService.fetchRepoActivity(repo: repo)
        } catch {
            repoError = error.localizedDescription
        }
    }
}
