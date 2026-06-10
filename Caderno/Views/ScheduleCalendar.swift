import SwiftUI
import SwiftData

// Linha do tempo: 05:00 às 23:00.
private let dayStartHour = 5
private let dayEndHour = 23
private let hourHeight: CGFloat = 56

// MARK: - Dia

struct DayCalendarView: View {
    let date: Date
    let blocks: [ScheduleBlock]
    let onTap: (ScheduleBlock) -> Void
    let onCreate: (Int) -> Void   // minutos do início sugerido

    @State private var now = Date()
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            ZStack(alignment: .topLeading) {
                // Grade de horas; toque em espaço vazio cria bloco naquele horário.
                VStack(spacing: 0) {
                    ForEach(dayStartHour...dayEndHour, id: \.self) { hour in
                        HStack(alignment: .top, spacing: 8) {
                            Text(String(format: "%02d:00", hour))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(Paper.inkSecondary)
                                .frame(width: 44, alignment: .trailing)
                            Rectangle()
                                .fill(Paper.line)
                                .frame(height: 1)
                                .padding(.top, 6)
                        }
                        .frame(height: hourHeight, alignment: .top)
                        .contentShape(Rectangle())
                        .onTapGesture { onCreate(hour * 60) }
                    }
                }

                // Blocos posicionados pelo horário.
                ForEach(blocks) { block in
                    blockView(block)
                }

                // Linha vermelha do horário atual.
                if Calendar.current.isDate(now, inSameDayAs: date) {
                    currentTimeLine
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .onReceive(timer) { now = $0 }
    }

    private func offset(forMinutes minutes: Int) -> CGFloat {
        CGFloat(minutes - dayStartHour * 60) / 60 * hourHeight
    }

    private func blockView(_ block: ScheduleBlock) -> some View {
        let top = offset(forMinutes: max(block.startMinutes, dayStartHour * 60))
        let height = max(28, offset(forMinutes: block.endMinutes) - top)
        return Button { onTap(block) } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(block.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text("\(block.startTime) – \(block.endTime)")
                    .font(.caption2)
                    .opacity(0.85)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: height, alignment: .top)
            .background(Color(hex: block.color).opacity(0.85), in: RoundedRectangle(cornerRadius: 8))
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .padding(.leading, 56)
        .offset(y: top + 7)
    }

    private var currentTimeLine: some View {
        let minutes = Calendar.current.component(.hour, from: now) * 60
            + Calendar.current.component(.minute, from: now)
        return HStack(spacing: 4) {
            Circle().fill(.red).frame(width: 7, height: 7)
            Rectangle().fill(.red).frame(height: 1.5)
        }
        .padding(.leading, 52)
        .offset(y: offset(forMinutes: minutes) + 7)
        .opacity(minutes >= dayStartHour * 60 && minutes <= dayEndHour * 60 ? 1 : 0)
    }
}

// MARK: - Semana

struct WeekCalendarView: View {
    let referenceDate: Date
    let blocks: [ScheduleBlock]
    let onTap: (ScheduleBlock) -> Void
    let onCreate: (Date, Int) -> Void

    private var calendar: Calendar {
        var cal = Calendar.current
        cal.locale = PTBR.locale
        return cal
    }

    private var weekDays: [Date] {
        let weekday = calendar.component(.weekday, from: referenceDate) - 1
        let start = calendar.date(byAdding: .day, value: -weekday,
                                  to: calendar.startOfDay(for: referenceDate))!
        return (0..<7).map { calendar.date(byAdding: .day, value: $0, to: start)! }
    }

    private let shortNames = ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"]

    var body: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 6) {
                ForEach(Array(weekDays.enumerated()), id: \.offset) { index, day in
                    VStack(spacing: 6) {
                        VStack(spacing: 0) {
                            Text(shortNames[index])
                                .font(.caption2)
                                .foregroundStyle(Paper.inkSecondary)
                            Text("\(calendar.component(.day, from: day))")
                                .font(.headline)
                                .foregroundStyle(calendar.isDateInToday(day) ? Paper.accentDark : Paper.ink)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(
                            calendar.isDateInToday(day) ? Paper.accent.opacity(0.15) : .clear,
                            in: RoundedRectangle(cornerRadius: 6)
                        )

                        let dayItems = blocks.filter { $0.occurs(on: day) }
                            .sorted { $0.startMinutes < $1.startMinutes }
                        ForEach(dayItems) { block in
                            Button { onTap(block) } label: {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(block.startTime)
                                        .font(.system(size: 9).monospacedDigit())
                                        .opacity(0.85)
                                    Text(block.title)
                                        .font(.caption2.weight(.medium))
                                        .lineLimit(2)
                                }
                                .padding(5)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(hex: block.color).opacity(0.85),
                                            in: RoundedRectangle(cornerRadius: 6))
                                .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            onCreate(day, 9 * 60)
                        } label: {
                            Image(systemName: "plus")
                                .font(.caption2)
                                .foregroundStyle(Paper.inkSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Paper.line.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
    }
}

// MARK: - Mês

struct MonthCalendarView: View {
    let referenceDate: Date
    let blocks: [ScheduleBlock]
    let onSelectDay: (Date) -> Void

    private var calendar: Calendar {
        var cal = Calendar.current
        cal.locale = PTBR.locale
        return cal
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let shortNames = ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"]

    // Células do grid: nil = vazio antes do dia 1.
    private var cells: [Date?] {
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: referenceDate))!
        let firstWeekday = calendar.component(.weekday, from: monthStart) - 1
        let dayCount = calendar.range(of: .day, in: .month, for: referenceDate)?.count ?? 30
        var result: [Date?] = Array(repeating: nil, count: firstWeekday)
        for day in 0..<dayCount {
            result.append(calendar.date(byAdding: .day, value: day, to: monthStart))
        }
        return result
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 6) {
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(shortNames, id: \.self) { name in
                        Text(name)
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                    }
                }
                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                        if let day {
                            dayCell(day)
                        } else {
                            Color.clear.frame(height: 74)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let dayItems = blocks.filter { $0.occurs(on: day) }
            .sorted { $0.startMinutes < $1.startMinutes }
        return Button {
            onSelectDay(day)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.caption.weight(calendar.isDateInToday(day) ? .bold : .regular))
                    .foregroundStyle(calendar.isDateInToday(day) ? Paper.accentDark : Paper.ink)
                ForEach(dayItems.prefix(3)) { block in
                    Text(block.title)
                        .font(.system(size: 8))
                        .lineLimit(1)
                        .padding(.horizontal, 3)
                        .padding(.vertical, 1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(hex: block.color).opacity(0.8),
                                    in: RoundedRectangle(cornerRadius: 3))
                        .foregroundStyle(.white)
                }
                if dayItems.count > 3 {
                    Text("+\(dayItems.count - 3)")
                        .font(.system(size: 8))
                        .foregroundStyle(Paper.inkSecondary)
                }
                Spacer(minLength: 0)
            }
            .padding(4)
            .frame(height: 74, alignment: .top)
            .frame(maxWidth: .infinity)
            .background(
                calendar.isDateInToday(day) ? Paper.accent.opacity(0.12) : Paper.card,
                in: RoundedRectangle(cornerRadius: 6)
            )
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Paper.line, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Editor de bloco

struct BlockEditorContext: Identifiable {
    let id = UUID()
    let block: ScheduleBlock?
    let date: Date
    var suggestedStart: Int = 9 * 60
}

struct BlockEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let context_: BlockEditorContext

    @State private var title = ""
    @State private var start = Date()
    @State private var end = Date()
    @State private var recurring = false
    @State private var color = BlockPalette.all[0].hex
    @State private var notes = ""

    init(context: BlockEditorContext) {
        self.context_ = context
    }

    private var weekdayLabel: String {
        let weekday = Calendar.current.component(.weekday, from: context_.date) - 1
        return PTBR.weekdayName(weekday)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Bloco") {
                    TextField("Título", text: $title)
                    DatePicker("Início", selection: $start, displayedComponents: [.hourAndMinute])
                    DatePicker("Fim", selection: $end, displayedComponents: [.hourAndMinute])
                }
                Section("Recorrência") {
                    Picker("Repete", selection: $recurring) {
                        Text("Só esse dia").tag(false)
                        Text("Todo(a) \(weekdayLabel)").tag(true)
                    }
                    .pickerStyle(.segmented)
                }
                Section("Cor") {
                    HStack(spacing: 10) {
                        ForEach(BlockPalette.all, id: \.hex) { option in
                            Button {
                                color = option.hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: option.hex))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle().strokeBorder(
                                            color == option.hex ? Paper.ink : .clear, lineWidth: 2
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(option.name)
                        }
                    }
                }
                Section("Notas") {
                    TextField("Notas (opcional)", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
                if context_.block != nil {
                    Section {
                        Button("Excluir bloco", role: .destructive) {
                            if let block = context_.block { context.delete(block) }
                            dismiss()
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(context_.block == nil ? "Novo bloco" : "Editar bloco")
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
        .frame(minWidth: 420, minHeight: 480)
        #endif
    }

    private func load() {
        if let block = context_.block {
            title = block.title
            start = date(fromMinutes: block.startMinutes)
            end = date(fromMinutes: block.endMinutes)
            recurring = block.dayOfWeek != nil
            color = block.color
            notes = block.notes ?? ""
        } else {
            start = date(fromMinutes: context_.suggestedStart)
            end = date(fromMinutes: context_.suggestedStart + 60)
        }
    }

    private func date(fromMinutes minutes: Int) -> Date {
        let cal = Calendar.current
        return cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0,
                        of: cal.startOfDay(for: context_.date)) ?? Date()
    }

    private func hhmm(_ date: Date) -> String {
        let cal = Calendar.current
        return String(format: "%02d:%02d",
                      cal.component(.hour, from: date),
                      cal.component(.minute, from: date))
    }

    private func save() {
        let weekday = Calendar.current.component(.weekday, from: context_.date) - 1
        let cleanNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        if let block = context_.block {
            block.title = title
            block.startTime = hhmm(start)
            block.endTime = hhmm(end)
            block.dayOfWeek = recurring ? weekday : nil
            block.specificDate = recurring ? nil : ScheduleBlock.dateKey(for: context_.date)
            block.color = color
            block.notes = cleanNotes.isEmpty ? nil : cleanNotes
        } else {
            let block = ScheduleBlock(
                title: title,
                startTime: hhmm(start),
                endTime: hhmm(end),
                dayOfWeek: recurring ? weekday : nil,
                specificDate: recurring ? nil : ScheduleBlock.dateKey(for: context_.date),
                color: color,
                notes: cleanNotes.isEmpty ? nil : cleanNotes
            )
            context.insert(block)
        }
        dismiss()
    }
}
