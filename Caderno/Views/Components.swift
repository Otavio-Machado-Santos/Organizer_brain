import SwiftUI
import SwiftData

// MARK: - Cartão padrão

struct PaperCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .background(Paper.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Paper.line, lineWidth: 1))
    }
}

extension View {
    func paperCard() -> some View { modifier(PaperCard()) }
}

// MARK: - Badges

struct StatusBadge: View {
    let status: String

    private var label: String {
        switch status {
        case "new": return "Nova"
        case "interpreted": return "Interpretada"
        case "confirmed": return "Confirmada"
        case "archived": return "Arquivada"
        case "inbox": return "Inbox"
        case "todo": return "A fazer"
        case "doing": return "Em foco"
        case "done": return "Concluída"
        default: return status
        }
    }

    private var color: Color {
        switch status {
        case "new", "inbox": return Paper.accent
        case "interpreted", "doing": return Paper.work
        case "confirmed", "done": return Paper.priorityLow
        case "archived": return Paper.inkSecondary
        default: return Paper.inkSecondary
        }
    }

    var body: some View {
        Text(label)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

struct AreaBadge: View {
    let area: String

    var body: some View {
        Text(area == "work" ? "Trabalho" : "Pessoal")
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background((area == "work" ? Paper.work : Paper.personal).opacity(0.15), in: Capsule())
            .foregroundStyle(area == "work" ? Paper.work : Paper.personal)
    }
}

struct PriorityBadge: View {
    let priority: String

    private var label: String {
        switch priority {
        case "high": return "Alta"
        case "medium": return "Média"
        default: return "Baixa"
        }
    }

    private var color: Color {
        switch priority {
        case "high": return Paper.priorityHigh
        case "medium": return Paper.priorityMedium
        default: return Paper.priorityLow
        }
    }

    var body: some View {
        Text(label)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - Linha de tarefa

struct TaskRowView: View {
    @Bindable var task: TaskItem

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.spring(duration: 0.3)) { task.toggleDone() }
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isDone ? Paper.priorityLow : Paper.inkSecondary)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 3) {
                Text(task.title)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? Paper.inkSecondary : Paper.ink)
                HStack(spacing: 6) {
                    AreaBadge(area: task.area)
                    if let priority = task.priority {
                        PriorityBadge(priority: priority)
                    }
                    if let project = task.project, !project.isEmpty {
                        Text(project)
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Captura rápida

struct QuickCaptureField: View {
    @Environment(\.modelContext) private var context
    @State private var text = ""
    @FocusState private var focused: Bool
    var onSaved: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "pencil.line")
                .foregroundStyle(Paper.accent)
            TextField("O que está na sua mente?", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .lineLimit(1...4)
                .focused($focused)
                .onSubmit(save)
            if !text.isEmpty {
                Button(action: save) {
                    Image(systemName: "arrow.up.circle.fill")
                        .foregroundStyle(Paper.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(Paper.card, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Paper.line, lineWidth: 1))
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        context.insert(Capture(rawText: trimmed))
        withAnimation { text = "" }
        onSaved?()
    }
}

// MARK: - Estado vazio

struct EmptyStateView: View {
    let icon: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.largeTitle)
                .foregroundStyle(Paper.accent.opacity(0.6))
            Text(message)
                .font(.callout)
                .foregroundStyle(Paper.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}
