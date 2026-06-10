import SwiftUI
import SwiftData

struct ScheduleView: View {
    @Query(sort: \ScheduleBlock.startTime) private var blocks: [ScheduleBlock]

    @State private var viewMode = "calendar"   // "calendar" | "list"
    @State private var period = "day"          // "day" | "week" | "month"
    @State private var referenceDate = Date()
    @State private var editorContext: BlockEditorContext?

    private var calendar: Calendar {
        var cal = Calendar.current
        cal.locale = PTBR.locale
        return cal
    }

    var body: some View {
        VStack(spacing: 12) {
            header

            HStack {
                Picker("Modo", selection: $viewMode) {
                    Text("Calendário").tag("calendar")
                    Text("Lista").tag("list")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)

                Picker("Período", selection: $period) {
                    Text("Dia").tag("day")
                    Text("Semana").tag("week")
                    Text("Mês").tag("month")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)

                Spacer()

                Button { step(-1) } label: { Image(systemName: "chevron.left") }
                Button("Hoje") { withAnimation { referenceDate = Date() } }
                Button { step(1) } label: { Image(systemName: "chevron.right") }
            }
            .padding(.horizontal, 20)

            Group {
                if viewMode == "calendar" {
                    switch period {
                    case "week":
                        WeekCalendarView(referenceDate: referenceDate, blocks: blocks,
                                         onTap: openEditor, onCreate: createBlock)
                    case "month":
                        MonthCalendarView(referenceDate: referenceDate, blocks: blocks) { day in
                            withAnimation {
                                referenceDate = day
                                period = "day"
                            }
                        }
                    default:
                        DayCalendarView(date: referenceDate, blocks: dayBlocks(referenceDate),
                                        onTap: openEditor, onCreate: { createBlock(referenceDate, $0) })
                    }
                } else {
                    scheduleList
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(.top, 16)
        .background(Paper.background)
        .navigationTitle("Rotina")
        .sheet(item: $editorContext) { ctx in
            BlockEditorSheet(context: ctx)
        }
        .animation(.spring(duration: 0.3), value: period)
        .animation(.spring(duration: 0.3), value: viewMode)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Rotina")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)
                Text(periodLabel)
                    .font(.subheadline)
                    .foregroundStyle(Paper.inkSecondary)
            }
            Spacer()
            Button {
                createBlock(referenceDate, 9 * 60)
            } label: {
                Label("Novo bloco", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .tint(Paper.accent)
        }
        .padding(.horizontal, 20)
    }

    private var periodLabel: String {
        switch period {
        case "week":
            let start = startOfWeek(referenceDate)
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
            return "Semana de \(PTBR.mediumDate(start)) a \(PTBR.mediumDate(end))"
        case "month":
            let formatter = DateFormatter()
            formatter.locale = PTBR.locale
            formatter.dateFormat = "MMMM 'de' yyyy"
            return formatter.string(from: referenceDate).capitalizedFirst
        default:
            return PTBR.longDate(referenceDate)
        }
    }

    private func step(_ direction: Int) {
        let component: Calendar.Component = period == "day" ? .day : period == "week" ? .weekOfYear : .month
        withAnimation {
            referenceDate = calendar.date(byAdding: component, value: direction, to: referenceDate) ?? referenceDate
        }
    }

    private func startOfWeek(_ date: Date) -> Date {
        let weekday = calendar.component(.weekday, from: date) - 1
        return calendar.date(byAdding: .day, value: -weekday, to: calendar.startOfDay(for: date)) ?? date
    }

    func dayBlocks(_ date: Date) -> [ScheduleBlock] {
        blocks.filter { $0.occurs(on: date) }.sorted { $0.startMinutes < $1.startMinutes }
    }

    private func openEditor(_ block: ScheduleBlock) {
        editorContext = BlockEditorContext(block: block, date: referenceDate)
    }

    private func createBlock(_ date: Date, _ startMinutes: Int) {
        editorContext = BlockEditorContext(block: nil, date: date, suggestedStart: startMinutes)
    }

    // MARK: - Lista

    @ViewBuilder
    private var scheduleList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                switch period {
                case "week":
                    ForEach(0..<7, id: \.self) { offset in
                        let day = calendar.date(byAdding: .day, value: offset, to: startOfWeek(referenceDate))!
                        let items = dayBlocks(day)
                        if !items.isEmpty {
                            listDaySection(day, items: items)
                        }
                    }
                case "month":
                    let range = calendar.range(of: .day, in: .month, for: referenceDate) ?? 1..<29
                    let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: referenceDate))!
                    ForEach(Array(range), id: \.self) { dayNumber in
                        let day = calendar.date(byAdding: .day, value: dayNumber - 1, to: monthStart)!
                        let items = dayBlocks(day)
                        if !items.isEmpty {
                            listDaySection(day, items: items)
                        }
                    }
                default:
                    let items = dayBlocks(referenceDate)
                    if items.isEmpty {
                        EmptyStateView(icon: "calendar", message: "Nenhum bloco neste dia.")
                    } else {
                        ForEach(items) { block in
                            BlockListRow(block: block) { openEditor(block) }
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func listDaySection(_ day: Date, items: [ScheduleBlock]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(PTBR.longDate(day))
                .font(.paperHeadline)
                .foregroundStyle(Paper.ink)
            ForEach(items) { block in
                BlockListRow(block: block) { openEditor(block) }
            }
        }
    }
}

struct BlockListRow: View {
    let block: ScheduleBlock
    let onTap: () -> Void

    private var recurrenceLabel: String {
        if let day = block.dayOfWeek {
            return "Todo(a) \(PTBR.weekdayName(day))"
        }
        return "Só esse dia"
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: block.color))
                    .frame(width: 5, height: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(block.title)
                        .font(.headline)
                        .foregroundStyle(Paper.ink)
                    HStack(spacing: 8) {
                        Text("\(block.startTime) – \(block.endTime)")
                            .font(.caption)
                            .foregroundStyle(Paper.inkSecondary)
                        Text(recurrenceLabel)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Paper.line.opacity(0.6), in: Capsule())
                            .foregroundStyle(Paper.inkSecondary)
                    }
                    if let notes = block.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.caption)
                            .foregroundStyle(Paper.inkSecondary)
                            .lineLimit(2)
                    }
                }
                Spacer()
            }
            .paperCard()
        }
        .buttonStyle(.plain)
    }
}
