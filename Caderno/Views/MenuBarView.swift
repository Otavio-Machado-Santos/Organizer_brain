#if os(macOS)
import SwiftUI
import SwiftData

// Painel da barra de menu: mostra o bloco de rotina atual, o próximo,
// e as tarefas em foco — para checagem rápida sem abrir o app.
struct MenuBarView: View {
    @Environment(\.modelContext) private var context
    @Query private var blocks: [ScheduleBlock]
    @Query(filter: #Predicate<TaskItem> { $0.status == "doing" }) private var focusTasks: [TaskItem]

    @State private var now = Date()
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    private var nowMinutes: Int {
        let cal = Calendar.current
        return cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
    }

    private var todayBlocks: [ScheduleBlock] {
        blocks.filter { $0.occurs(on: now) }.sorted { $0.startMinutes < $1.startMinutes }
    }

    private var currentBlock: ScheduleBlock? {
        todayBlocks.first { $0.startMinutes <= nowMinutes && nowMinutes < $0.endMinutes }
    }

    private var nextBlock: ScheduleBlock? {
        todayBlocks.first { $0.startMinutes > nowMinutes }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(PTBR.longDate(now))
                .font(.paperHeadline)
                .foregroundStyle(Paper.ink)

            if let block = currentBlock {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Agora", systemImage: "clock.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Paper.inkSecondary)
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(hex: block.color))
                            .frame(width: 4, height: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(block.title)
                                .font(.headline)
                                .foregroundStyle(Paper.ink)
                            Text("\(block.startTime) – \(block.endTime)")
                                .font(.caption)
                                .foregroundStyle(Paper.inkSecondary)
                        }
                    }
                }
            } else {
                Label("Nenhum bloco agora — tempo livre", systemImage: "leaf")
                    .font(.callout)
                    .foregroundStyle(Paper.inkSecondary)
            }

            if let next = nextBlock {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.right.circle")
                        .foregroundStyle(Paper.accent)
                    Text("Próximo: \(next.title) às \(next.startTime)")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }
            }

            if !focusTasks.isEmpty {
                Divider()
                Text("Em foco")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Paper.inkSecondary)
                ForEach(focusTasks.prefix(3)) { task in
                    Button {
                        withAnimation { task.toggleDone() }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(task.isDone ? Paper.work : Paper.inkSecondary)
                            Text(task.title)
                                .font(.callout)
                                .foregroundStyle(Paper.ink)
                                .lineLimit(1)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            MenuBarCaptureField()
        }
        .padding(14)
        .frame(width: 300)
        .background(Paper.background)
        .onReceive(timer) { now = $0 }
    }
}

// Captura rápida direto da barra de menu.
struct MenuBarCaptureField: View {
    @Environment(\.modelContext) private var context
    @State private var text = ""

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "pencil.line")
                .foregroundStyle(Paper.accent)
            TextField("O que está na sua mente?", text: $text)
                .textFieldStyle(.plain)
                .onSubmit {
                    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    context.insert(Capture(rawText: trimmed))
                    text = ""
                }
        }
        .padding(8)
        .background(Paper.card, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Paper.line, lineWidth: 1))
    }
}
#endif
