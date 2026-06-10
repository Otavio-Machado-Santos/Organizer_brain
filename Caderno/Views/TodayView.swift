import SwiftUI
import SwiftData

struct TodayView: View {
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var allTasks: [TaskItem]
    @Query(sort: \Capture.createdAt, order: .reverse) private var allCaptures: [Capture]

    private var activeTasks: [TaskItem] { allTasks.filter { $0.status != "archived" } }
    private var doneCount: Int { activeTasks.filter(\.isDone).count }
    private var focusTasks: [TaskItem] { activeTasks.filter { $0.status == "doing" } }
    private var nextTasks: [TaskItem] {
        activeTasks.filter { $0.status == "todo" || $0.status == "inbox" }.prefix(5).map { $0 }
    }
    private var newCaptures: [Capture] { allCaptures.filter { $0.status == "new" } }
    private var recentCaptures: [Capture] { Array(allCaptures.prefix(3)) }
    private var pendingWork: Int { activeTasks.filter { $0.area == "work" && !$0.isDone }.count }
    private var pendingPersonal: Int { activeTasks.filter { $0.area == "personal" && !$0.isDone }.count }

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header

                LazyVGrid(columns: columns, spacing: 12) {
                    progressCard
                    statCard(title: "Inbox", value: "\(newCaptures.count)",
                             subtitle: "capturas a processar", icon: "tray", color: Paper.accent)
                    statCard(title: "Trabalho", value: "\(pendingWork)",
                             subtitle: "tarefas pendentes", icon: "briefcase", color: Paper.work)
                    statCard(title: "Pessoal", value: "\(pendingPersonal)",
                             subtitle: "tarefas pendentes", icon: "heart", color: Paper.personal)
                }

                if !focusTasks.isEmpty {
                    section("Em Foco") {
                        ForEach(focusTasks) { task in
                            TaskRowView(task: task)
                                .paperCard()
                        }
                    }
                }

                section("Próximas") {
                    if nextTasks.isEmpty {
                        EmptyStateView(icon: "checkmark.seal", message: "Nada na fila. Bom sinal!")
                    } else {
                        ForEach(nextTasks) { task in
                            TaskRowView(task: task)
                                .paperCard()
                        }
                    }
                }

                section("Capturas Recentes") {
                    if recentCaptures.isEmpty {
                        EmptyStateView(icon: "pencil.line", message: "Capture o que está na sua mente.")
                    } else {
                        ForEach(recentCaptures) { capture in
                            CaptureRowCompact(capture: capture)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Hoje")
        .animation(.spring(duration: 0.3), value: doneCount)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(PTBR.longDate(Date()))
                .font(.paperTitle)
                .foregroundStyle(Paper.ink)
            Text("Seu caderno do dia")
                .font(.subheadline)
                .foregroundStyle(Paper.inkSecondary)
        }
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Progresso", systemImage: "chart.pie")
                .font(.caption.weight(.medium))
                .foregroundStyle(Paper.inkSecondary)
            Text("\(doneCount)/\(activeTasks.count)")
                .font(.title2.weight(.bold))
                .foregroundStyle(Paper.ink)
            ProgressView(value: activeTasks.isEmpty ? 0 : Double(doneCount) / Double(activeTasks.count))
                .tint(Paper.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard()
    }

    private func statCard(title: String, value: String, subtitle: String,
                          icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.medium))
                .foregroundStyle(color)
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(Paper.ink)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(Paper.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard()
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.paperTitle2)
                .foregroundStyle(Paper.ink)
            content()
        }
    }
}

struct CaptureRowCompact: View {
    let capture: Capture

    private var borderColor: Color {
        switch capture.status {
        case "new": return Paper.accent
        case "interpreted": return Paper.work
        case "confirmed": return Paper.priorityLow
        default: return Paper.inkSecondary
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(borderColor)
                .frame(width: 4)
            VStack(alignment: .leading, spacing: 6) {
                Text(capture.rawText)
                    .lineLimit(2)
                    .foregroundStyle(Paper.ink)
                HStack {
                    StatusBadge(status: capture.status)
                    Spacer()
                    Text(PTBR.shortTime(capture.createdAt))
                        .font(.caption2)
                        .foregroundStyle(Paper.inkSecondary)
                }
            }
            .padding(12)
        }
        .background(Paper.card, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Paper.line, lineWidth: 1))
    }
}
