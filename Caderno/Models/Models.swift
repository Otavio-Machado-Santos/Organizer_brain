import Foundation
import SwiftData

// Item estruturado extraído de uma captura pela IA.
struct ExtractedItem: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var type: String        // "task" | "note" | "idea" | "reminder"
    var title: String
    var detail: String?
    var area: String        // "work" | "personal"
    var dueDateHint: String?
    var priorityHint: String?
    var confidence: Double?

    enum CodingKeys: String, CodingKey {
        case type, title, detail = "description", area, dueDateHint, priorityHint, confidence
    }
}

@Model
final class Capture {
    @Attribute(.unique) var id: UUID
    var type: String            // "text" | "audio"
    var rawText: String
    var source: String?
    var status: String          // "new" | "interpreted" | "confirmed" | "archived"
    var processedAt: Date?
    var createdAt: Date
    var extractedItemsJSON: String?

    init(rawText: String, type: String = "text", source: String? = nil) {
        self.id = UUID()
        self.type = type
        self.rawText = rawText
        self.source = source
        self.status = "new"
        self.createdAt = Date()
    }

    var extractedItems: [ExtractedItem]? {
        get {
            guard let json = extractedItemsJSON, let data = json.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode([ExtractedItem].self, from: data)
        }
        set {
            guard let newValue, let data = try? JSONEncoder().encode(newValue) else {
                extractedItemsJSON = nil
                return
            }
            extractedItemsJSON = String(data: data, encoding: .utf8)
        }
    }
}

// Projeto: agrupa tarefas (pelo nome) e opcionalmente um repo do GitHub
// ("owner/repo") para análise de commits/PRs por projeto.
@Model
final class Project {
    @Attribute(.unique) var id: UUID
    var name: String
    var area: String            // "work" | "personal"
    var color: String           // hex
    var githubRepo: String?     // "owner/repo"
    var detail: String?
    var createdAt: Date

    init(name: String, area: String = "work", color: String = "#C9A87C",
         githubRepo: String? = nil, detail: String? = nil) {
        self.id = UUID()
        self.name = name
        self.area = area
        self.color = color
        self.githubRepo = githubRepo
        self.detail = detail
        self.createdAt = Date()
    }
}

// "Task" colide com _Concurrency.Task, então o modelo se chama TaskItem.
@Model
final class TaskItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var area: String            // "work" | "personal"
    var status: String          // "inbox" | "todo" | "doing" | "done" | "archived"
    var priority: String?       // "low" | "medium" | "high"
    var project: String?
    var dueAt: Date?
    var scheduledFor: Date?
    var sourceCaptureId: UUID?
    var createdAt: Date
    var updatedAt: Date

    init(title: String, area: String = "work", status: String = "todo",
         priority: String? = nil, project: String? = nil,
         dueAt: Date? = nil, sourceCaptureId: UUID? = nil) {
        self.id = UUID()
        self.title = title
        self.area = area
        self.status = status
        self.priority = priority
        self.project = project
        self.dueAt = dueAt
        self.sourceCaptureId = sourceCaptureId
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var isDone: Bool { status == "done" }

    func toggleDone() {
        status = isDone ? "todo" : "done"
        updatedAt = Date()
    }
}

@Model
final class Note {
    @Attribute(.unique) var id: UUID
    var title: String
    var body: String
    var area: String            // "work" | "personal"
    var createdAt: Date
    var updatedAt: Date

    init(title: String, body: String = "", area: String = "personal") {
        self.id = UUID()
        self.title = title
        self.body = body
        self.area = area
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

@Model
final class DailyReview {
    @Attribute(.unique) var id: UUID
    var date: Date
    var summary: String
    var completedTasksJSON: String
    var pendingTasksJSON: String
    var capturedItemsJSON: String
    var tomorrowSuggestionsJSON: String
    var createdAt: Date

    init(date: Date, summary: String, completedTasks: [String], pendingTasks: [String],
         capturedItems: [String], tomorrowSuggestions: [String]) {
        self.id = UUID()
        self.date = date
        self.summary = summary
        self.completedTasksJSON = Self.encode(completedTasks)
        self.pendingTasksJSON = Self.encode(pendingTasks)
        self.capturedItemsJSON = Self.encode(capturedItems)
        self.tomorrowSuggestionsJSON = Self.encode(tomorrowSuggestions)
        self.createdAt = Date()
    }

    var completedTasks: [String] { Self.decode(completedTasksJSON) }
    var pendingTasks: [String] { Self.decode(pendingTasksJSON) }
    var capturedItems: [String] { Self.decode(capturedItemsJSON) }
    var tomorrowSuggestions: [String] { Self.decode(tomorrowSuggestionsJSON) }

    private static func encode(_ items: [String]) -> String {
        guard let data = try? JSONEncoder().encode(items) else { return "[]" }
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    private static func decode(_ json: String) -> [String] {
        guard let data = json.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }
}

@Model
final class ScheduleBlock {
    @Attribute(.unique) var id: UUID
    var title: String
    var startTime: String       // "HH:MM"
    var endTime: String         // "HH:MM"
    var dayOfWeek: Int?         // 0=Dom..6=Sáb; nil = avulso
    var specificDate: String?   // "yyyy-MM-dd"; nil = recorrente
    var color: String           // hex
    var notes: String?
    var createdAt: Date

    init(title: String, startTime: String, endTime: String,
         dayOfWeek: Int? = nil, specificDate: String? = nil,
         color: String = "#C9A87C", notes: String? = nil) {
        self.id = UUID()
        self.title = title
        self.startTime = startTime
        self.endTime = endTime
        self.dayOfWeek = dayOfWeek
        self.specificDate = specificDate
        self.color = color
        self.notes = notes
        self.createdAt = Date()
    }

    var startMinutes: Int { Self.minutes(from: startTime) }
    var endMinutes: Int { Self.minutes(from: endTime) }

    static func minutes(from hhmm: String) -> Int {
        let parts = hhmm.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return 0 }
        return parts[0] * 60 + parts[1]
    }

    static func dateKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    // O bloco se aplica a um dia do calendário? (avulso na data, ou recorrente no dia da semana)
    func occurs(on date: Date, calendar: Calendar = .current) -> Bool {
        if let specificDate {
            return specificDate == Self.dateKey(for: date)
        }
        if let dayOfWeek {
            return (calendar.component(.weekday, from: date) - 1) == dayOfWeek
        }
        return false
    }
}
