import SwiftUI
import SwiftData
import Charts

struct ReportsView: View {
    @Query private var allTasks: [TaskItem]
    @Query private var allCaptures: [Capture]

    @State private var period = "week"   // "week" | "month" | "year"

    private var calendar: Calendar { Calendar.current }

    private var periodStart: Date {
        let now = Date()
        switch period {
        case "month": return calendar.date(byAdding: .month, value: -1, to: now)!
        case "year": return calendar.date(byAdding: .year, value: -1, to: now)!
        default: return calendar.date(byAdding: .day, value: -7, to: now)!
        }
    }

    private var tasksInPeriod: [TaskItem] { allTasks.filter { $0.createdAt >= periodStart } }
    private var completedInPeriod: [TaskItem] {
        allTasks.filter { $0.isDone && $0.updatedAt >= periodStart }
    }
    private var capturesInPeriod: [Capture] { allCaptures.filter { $0.createdAt >= periodStart } }

    private var completionRate: Int {
        let total = tasksInPeriod.count
        guard total > 0 else { return 0 }
        return Int(Double(tasksInPeriod.filter(\.isDone).count) / Double(total) * 100)
    }

    // Dias consecutivos (terminando hoje ou ontem) com ao menos 1 tarefa concluída.
    private var streak: Int {
        let doneDays = Set(allTasks.filter(\.isDone).map { calendar.startOfDay(for: $0.updatedAt) })
        var day = calendar.startOfDay(for: Date())
        if !doneDays.contains(day) {
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        var count = 0
        while doneDays.contains(day) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }

    private var dailyAverage: String {
        let days = max(1, calendar.dateComponents([.day], from: periodStart, to: Date()).day ?? 1)
        return String(format: "%.1f", Double(completedInPeriod.count) / Double(days))
    }

    struct DayBucket: Identifiable {
        let id: Date
        let label: String
        let completed: Int
        let created: Int
        let captures: Int
    }

    private var buckets: [DayBucket] {
        let bucketCount: Int
        let component: Calendar.Component
        switch period {
        case "month": bucketCount = 30; component = .day
        case "year": bucketCount = 12; component = .month
        default: bucketCount = 7; component = .day
        }

        let formatter = DateFormatter()
        formatter.locale = PTBR.locale
        formatter.dateFormat = component == .month ? "MMM" : "dd/MM"

        return (0..<bucketCount).reversed().map { offset in
            let date = calendar.date(byAdding: component, value: -offset, to: Date())!
            let matches: (Date) -> Bool = { other in
                component == .month
                    ? self.calendar.isDate(other, equalTo: date, toGranularity: .month)
                    : self.calendar.isDate(other, inSameDayAs: date)
            }
            return DayBucket(
                id: date,
                label: formatter.string(from: date),
                completed: allTasks.filter { $0.isDone && matches($0.updatedAt) }.count,
                created: allTasks.filter { matches($0.createdAt) }.count,
                captures: allCaptures.filter { matches($0.createdAt) }.count
            )
        }
    }

    struct ProjectStat: Identifiable {
        let id: String
        let completed: Int
        let total: Int
    }

    private var projectStats: [ProjectStat] {
        let grouped = Dictionary(grouping: allTasks.filter { $0.project != nil && !$0.project!.isEmpty },
                                 by: { $0.project! })
        return grouped.map { name, tasks in
            ProjectStat(id: name, completed: tasks.filter(\.isDone).count, total: tasks.count)
        }
        .sorted { $0.total > $1.total }
        .prefix(5)
        .map { $0 }
    }

    private let kpiColumns = [GridItem(.adaptive(minimum: 130), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Relatórios")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)

                Picker("Período", selection: $period) {
                    Text("Semana").tag("week")
                    Text("Mês").tag("month")
                    Text("Ano").tag("year")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 300)

                LazyVGrid(columns: kpiColumns, spacing: 10) {
                    kpi("Concluídas", "\(completedInPeriod.count)", "checkmark.circle")
                    kpi("Taxa", "\(completionRate)%", "percent")
                    kpi("Criadas", "\(tasksInPeriod.count)", "plus.circle")
                    kpi("Capturas", "\(capturesInPeriod.count)", "tray")
                    kpi("Sequência", "\(streak)d", "flame")
                    kpi("Média", dailyAverage, "gauge")
                }

                chartCard("Atividade") {
                    Chart(buckets) { bucket in
                        BarMark(x: .value("Dia", bucket.label),
                                y: .value("Concluídas", bucket.completed))
                            .foregroundStyle(by: .value("Tipo", "Concluídas"))
                            .position(by: .value("Tipo", "Concluídas"))
                        BarMark(x: .value("Dia", bucket.label),
                                y: .value("Criadas", bucket.created))
                            .foregroundStyle(by: .value("Tipo", "Criadas"))
                            .position(by: .value("Tipo", "Criadas"))
                    }
                    .chartForegroundStyleScale([
                        "Concluídas": Paper.work,
                        "Criadas": Paper.accent,
                    ])
                    .frame(height: 200)
                }

                chartCard("Por área") {
                    let workDone = completedInPeriod.filter { $0.area == "work" }.count
                    let personalDone = completedInPeriod.count - workDone
                    if completedInPeriod.isEmpty {
                        EmptyStateView(icon: "chart.pie", message: "Sem tarefas concluídas no período.")
                    } else {
                        Chart {
                            SectorMark(angle: .value("Total", workDone),
                                       innerRadius: .ratio(0.6), angularInset: 2)
                                .foregroundStyle(Paper.work)
                                .annotation(position: .overlay) {
                                    if workDone > 0 { Text("\(workDone)").font(.caption).foregroundStyle(.white) }
                                }
                            SectorMark(angle: .value("Total", personalDone),
                                       innerRadius: .ratio(0.6), angularInset: 2)
                                .foregroundStyle(Paper.personal)
                                .annotation(position: .overlay) {
                                    if personalDone > 0 { Text("\(personalDone)").font(.caption).foregroundStyle(.white) }
                                }
                        }
                        .frame(height: 180)
                        HStack(spacing: 16) {
                            legend("Trabalho", Paper.work)
                            legend("Pessoal", Paper.personal)
                        }
                    }
                }

                if !projectStats.isEmpty {
                    chartCard("Projetos em destaque") {
                        VStack(spacing: 10) {
                            ForEach(projectStats) { stat in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(stat.id)
                                            .font(.callout.weight(.medium))
                                            .foregroundStyle(Paper.ink)
                                        Spacer()
                                        Text("\(stat.completed)/\(stat.total)")
                                            .font(.caption)
                                            .foregroundStyle(Paper.inkSecondary)
                                    }
                                    ProgressView(value: Double(stat.completed) / Double(max(1, stat.total)))
                                        .tint(Paper.accent)
                                }
                            }
                        }
                    }
                }

                chartCard("Ritmo de capturas") {
                    Chart(buckets) { bucket in
                        BarMark(x: .value("Dia", bucket.label),
                                y: .value("Capturas", bucket.captures))
                            .foregroundStyle(Paper.accent)
                            .cornerRadius(3)
                    }
                    .frame(height: 160)
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Relatórios")
        .animation(.spring(duration: 0.3), value: period)
    }

    private func kpi(_ title: String, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.medium))
                .foregroundStyle(Paper.inkSecondary)
            Text(value)
                .font(.title3.weight(.bold))
                .foregroundStyle(Paper.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard()
    }

    private func chartCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.paperTitle2)
                .foregroundStyle(Paper.ink)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard()
    }

    private func legend(_ label: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption).foregroundStyle(Paper.inkSecondary)
        }
    }
}
