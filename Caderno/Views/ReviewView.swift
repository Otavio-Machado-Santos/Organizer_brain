import SwiftUI
import SwiftData

struct ReviewView: View {
    @Environment(\.modelContext) private var context
    @Query private var allTasks: [TaskItem]
    @Query private var allCaptures: [Capture]
    @Query(sort: \DailyReview.date, order: .reverse) private var reviews: [DailyReview]

    @State private var generating = false
    @State private var result: DailyReviewResult?
    @State private var errorMessage: String?
    @State private var saved = false

    private var calendar: Calendar { Calendar.current }

    private var todayCompleted: [TaskItem] {
        allTasks.filter { $0.isDone && calendar.isDateInToday($0.updatedAt) }
    }
    private var pending: [TaskItem] {
        allTasks.filter { !$0.isDone && $0.status != "archived" }
    }
    private var todayCaptures: [Capture] {
        allCaptures.filter { calendar.isDateInToday($0.createdAt) }
    }
    private var todayReview: DailyReview? {
        reviews.first { calendar.isDateInToday($0.date) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Revisão Diária")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)
                Text(PTBR.longDate(Date()))
                    .font(.subheadline)
                    .foregroundStyle(Paper.inkSecondary)

                HStack(spacing: 10) {
                    stat("Concluídas", "\(todayCompleted.count)", Paper.work)
                    stat("Pendentes", "\(pending.count)", Paper.accent)
                    stat("Capturas", "\(todayCaptures.count)", Paper.personal)
                }

                if let existing = todayReview, result == nil {
                    ReviewCard(summary: existing.summary,
                               completed: existing.completedTasks,
                               pending: existing.pendingTasks,
                               captured: existing.capturedItems,
                               suggestions: existing.tomorrowSuggestions)
                    Text("O dia de hoje já foi fechado. ✓")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                } else if let result {
                    ReviewCard(summary: result.summary,
                               completed: result.completedTasks,
                               pending: result.pendingTasks,
                               captured: result.capturedItems,
                               suggestions: result.tomorrowSuggestions)
                    if !saved {
                        Button {
                            saveReview(result)
                        } label: {
                            Label("Salvar revisão", systemImage: "tray.and.arrow.down")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Paper.work)
                    } else {
                        Label("Revisão salva", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Paper.work)
                    }
                } else {
                    Button {
                        generate()
                    } label: {
                        if generating {
                            HStack {
                                ProgressView().controlSize(.small)
                                Text("Fechando o dia…")
                            }
                        } else {
                            Label("Fechar o dia", systemImage: "moon.stars")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Paper.accent)
                    .controlSize(.large)
                    .disabled(generating)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(Paper.priorityHigh)
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Revisão Diária")
        .animation(.spring(duration: 0.3), value: result != nil)
    }

    private func stat(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(Paper.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard()
    }

    private func generate() {
        generating = true
        errorMessage = nil
        let completed = todayCompleted.map(\.title)
        let pendingTitles = pending.map(\.title)
        let captured = todayCaptures.map(\.rawText)
        Task {
            do {
                let review = try await AIService.generateDailyReview(
                    completedTasks: completed,
                    pendingTasks: pendingTitles,
                    capturedTexts: captured
                )
                await MainActor.run {
                    result = review
                    generating = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    generating = false
                }
            }
        }
    }

    private func saveReview(_ result: DailyReviewResult) {
        let review = DailyReview(
            date: Date(),
            summary: result.summary,
            completedTasks: result.completedTasks,
            pendingTasks: result.pendingTasks,
            capturedItems: result.capturedItems,
            tomorrowSuggestions: result.tomorrowSuggestions
        )
        context.insert(review)
        withAnimation { saved = true }
    }
}

struct ReviewCard: View {
    let summary: String
    let completed: [String]
    let pending: [String]
    let captured: [String]
    let suggestions: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(summary)
                .font(.system(.body, design: .serif))
                .foregroundStyle(Paper.ink)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Paper.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))

            reviewSection("Concluídas", items: completed, icon: "checkmark.circle", color: Paper.work)
            reviewSection("Pendências", items: Array(pending.prefix(5)), icon: "clock", color: Paper.accent)
            reviewSection("Capturas relevantes", items: captured, icon: "tray", color: Paper.personal)
            reviewSection("Sugestões para amanhã", items: suggestions, icon: "sunrise", color: Paper.accentDark)
        }
        .paperCard()
    }

    @ViewBuilder
    private func reviewSection(_ title: String, items: [String], icon: String, color: Color) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Label(title, systemImage: icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(color)
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 6) {
                        Text("•").foregroundStyle(color)
                        Text(item)
                            .font(.callout)
                            .foregroundStyle(Paper.ink)
                    }
                }
            }
        }
    }
}
