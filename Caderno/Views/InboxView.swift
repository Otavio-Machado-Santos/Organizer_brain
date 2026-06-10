import SwiftUI
import SwiftData

struct InboxView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Capture> { $0.status == "new" || $0.status == "interpreted" },
           sort: \Capture.createdAt, order: .reverse)
    private var captures: [Capture]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Inbox")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)
                Text("Capturas aguardando processamento")
                    .font(.subheadline)
                    .foregroundStyle(Paper.inkSecondary)

                if captures.isEmpty {
                    EmptyStateView(icon: "tray", message: "Inbox zerada. Tudo processado!")
                } else {
                    ForEach(captures) { capture in
                        CaptureCard(capture: capture)
                    }
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Inbox")
        .animation(.spring(duration: 0.3), value: captures.count)
    }
}

struct CaptureCard: View {
    @Environment(\.modelContext) private var context
    @Bindable var capture: Capture

    @State private var expanded = false
    @State private var processing = false
    @State private var errorMessage: String?
    @State private var selectedItems: Set<UUID> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring(duration: 0.3)) { expanded.toggle() }
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(capture.rawText)
                        .lineLimit(expanded ? nil : 2)
                        .foregroundStyle(Paper.ink)
                        .multilineTextAlignment(.leading)
                    HStack {
                        StatusBadge(status: capture.status)
                        Text(PTBR.mediumDate(capture.createdAt) + " · " + PTBR.shortTime(capture.createdAt))
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                        Spacer()
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                    }
                }
            }
            .buttonStyle(.plain)

            if let items = capture.extractedItems, !items.isEmpty {
                extractedList(items)
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Paper.priorityHigh)
            }

            HStack {
                if capture.extractedItems == nil {
                    Button {
                        process()
                    } label: {
                        if processing {
                            ProgressView().controlSize(.small)
                        } else {
                            Label("Processar com IA", systemImage: "sparkles")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Paper.accent)
                    .disabled(processing)
                } else if !selectedItems.isEmpty {
                    Button {
                        confirmSelected()
                    } label: {
                        Label("Salvar \(selectedItems.count) item(ns)", systemImage: "checkmark")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Paper.work)
                }

                Spacer()

                Button {
                    withAnimation { capture.status = "archived" }
                } label: {
                    Label("Arquivar", systemImage: "archivebox")
                }
                .buttonStyle(.bordered)
                .foregroundStyle(Paper.inkSecondary)
            }
        }
        .paperCard()
    }

    @ViewBuilder
    private func extractedList(_ items: [ExtractedItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Itens extraídos")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Paper.inkSecondary)
            ForEach(items) { item in
                Button {
                    if selectedItems.contains(item.id) {
                        selectedItems.remove(item.id)
                    } else {
                        selectedItems.insert(item.id)
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: selectedItems.contains(item.id)
                              ? "checkmark.square.fill" : "square")
                            .foregroundStyle(Paper.accent)
                        Image(systemName: icon(for: item.type))
                            .foregroundStyle(Paper.accentDark)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .foregroundStyle(Paper.ink)
                            HStack(spacing: 6) {
                                AreaBadge(area: item.area)
                                if let hint = item.priorityHint {
                                    PriorityBadge(priority: hint)
                                }
                                if let due = item.dueDateHint {
                                    Text(due)
                                        .font(.caption2)
                                        .foregroundStyle(Paper.inkSecondary)
                                }
                            }
                        }
                        Spacer()
                    }
                    .padding(8)
                    .background(Paper.background, in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func icon(for type: String) -> String {
        switch type {
        case "task": return "checklist"
        case "note": return "note.text"
        case "idea": return "lightbulb"
        case "reminder": return "bell"
        default: return "doc"
        }
    }

    private func process() {
        processing = true
        errorMessage = nil
        Task {
            do {
                let items = try await AIService.processCapture(rawText: capture.rawText)
                await MainActor.run {
                    capture.extractedItems = items
                    capture.status = "interpreted"
                    capture.processedAt = Date()
                    selectedItems = Set(items.map(\.id))
                    processing = false
                    expanded = true
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    processing = false
                }
            }
        }
    }

    private func confirmSelected() {
        guard let items = capture.extractedItems else { return }
        for item in items where selectedItems.contains(item.id) {
            switch item.type {
            case "note", "idea":
                context.insert(Note(title: item.title, body: item.detail ?? "", area: item.area))
            default:
                context.insert(TaskItem(title: item.title, area: item.area, status: "todo",
                                        priority: item.priorityHint,
                                        sourceCaptureId: capture.id))
            }
        }
        withAnimation {
            capture.status = "confirmed"
            selectedItems = []
        }
    }
}
