import Foundation

enum AIProvider: String, CaseIterable, Identifiable {
    case openAI = "openai"
    case groq = "groq"
    case google = "google"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .openAI: return "OpenAI"
        case .groq: return "Groq"
        case .google: return "Google Gemini"
        }
    }

    var keychainAccount: String {
        switch self {
        case .openAI: return "OPENAI_API_KEY"
        case .groq: return "GROQ_API_KEY"
        case .google: return "GOOGLE_API_KEY"
        }
    }

    var defaultModel: String {
        switch self {
        case .openAI: return "gpt-5.4-mini"
        case .groq: return "openai/gpt-oss-120b"
        case .google: return "gemini-3.5-flash"
        }
    }
}

enum AIError: LocalizedError {
    case missingKey(AIProvider)
    case badResponse(String)

    var errorDescription: String? {
        switch self {
        case .missingKey(let provider):
            return "Configure a chave da \(provider.displayName) em Ajustes antes de usar a IA."
        case .badResponse(let detail):
            return "A IA retornou uma resposta inválida: \(detail)"
        }
    }
}

struct DailyReviewResult: Codable {
    var summary: String
    var completedTasks: [String]
    var pendingTasks: [String]
    var capturedItems: [String]
    var tomorrowSuggestions: [String]
}

struct DeliveryReportResult: Codable {
    var headline: String
    var narrative: String
    var highlights: [String]
}

// Tarefa classificada a partir de uma fala/captura.
struct ClassifiedTask: Codable {
    var title: String
    var detail: String?
    var area: String            // "work" | "personal"
    var project: String?        // nome de projeto existente, ou null
    var priority: String?       // "low" | "medium" | "high"
}

// Cliente direto via URLSession — sem SDK. Groq e Gemini expõem endpoints
// compatíveis com o formato chat/completions da OpenAI.
struct AIService {
    static var activeProvider: AIProvider {
        get {
            let raw = UserDefaults.standard.string(forKey: "aiProvider") ?? AIProvider.openAI.rawValue
            return AIProvider(rawValue: raw) ?? .openAI
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "aiProvider") }
    }

    static func endpoint(for provider: AIProvider) -> URL {
        switch provider {
        case .openAI: return URL(string: "https://api.openai.com/v1/chat/completions")!
        case .groq: return URL(string: "https://api.groq.com/openai/v1/chat/completions")!
        case .google: return URL(string: "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions")!
        }
    }

    // Extrai itens estruturados (tarefas, notas, ideias, lembretes) de uma captura.
    static func processCapture(rawText: String) async throws -> [ExtractedItem] {
        let system = """
        Você é um assistente de organização pessoal. Receberá um texto capturado rapidamente \
        (pode ser transcrição de áudio, nota solta, desabafo). Extraia itens acionáveis e retorne \
        APENAS um JSON com a chave "items": uma lista de objetos com os campos:
        - "type": "task" | "note" | "idea" | "reminder"
        - "title": título curto e claro em português
        - "description": detalhe opcional (ou null)
        - "area": "work" se for de trabalho, "personal" se for pessoal
        - "dueDateHint": dica de prazo mencionada (ex: "amanhã", "sexta") ou null
        - "priorityHint": "low" | "medium" | "high" ou null
        - "confidence": número de 0 a 1
        Se o texto não tiver nada acionável, retorne {"items": []}.
        """
        let content = try await chat(system: system, user: rawText)
        struct Wrapper: Codable { var items: [ExtractedItem] }
        guard let data = content.data(using: .utf8) else {
            throw AIError.badResponse("conteúdo vazio")
        }
        do {
            return try JSONDecoder().decode(Wrapper.self, from: data).items
        } catch {
            // Alguns modelos retornam a lista direto, sem o wrapper.
            if let items = try? JSONDecoder().decode([ExtractedItem].self, from: data) {
                return items
            }
            throw AIError.badResponse(error.localizedDescription)
        }
    }

    // Gera a revisão do dia em tom encorajador.
    static func generateDailyReview(completedTasks: [String], pendingTasks: [String],
                                    capturedTexts: [String]) async throws -> DailyReviewResult {
        let system = """
        Você é um assistente de produtividade pessoal, em português brasileiro, com tom \
        encorajador e direto. Receberá os dados do dia do usuário e deve retornar APENAS um JSON com:
        - "summary": parágrafo de 2-3 frases resumindo o dia em tom positivo e encorajador
        - "completedTasks": lista das tarefas concluídas (reescritas de forma limpa)
        - "pendingTasks": as 5 pendências mais importantes
        - "capturedItems": capturas relevantes do dia (resumidas)
        - "tomorrowSuggestions": 2-3 sugestões práticas para amanhã
        """
        let user = """
        Tarefas concluídas hoje:
        \(completedTasks.isEmpty ? "(nenhuma)" : completedTasks.map { "- \($0)" }.joined(separator: "\n"))

        Tarefas pendentes:
        \(pendingTasks.isEmpty ? "(nenhuma)" : pendingTasks.map { "- \($0)" }.joined(separator: "\n"))

        Capturas do dia:
        \(capturedTexts.isEmpty ? "(nenhuma)" : capturedTexts.map { "- \($0)" }.joined(separator: "\n"))
        """
        let content = try await chat(system: system, user: user)
        guard let data = content.data(using: .utf8) else {
            throw AIError.badResponse("conteúdo vazio")
        }
        do {
            return try JSONDecoder().decode(DailyReviewResult.self, from: data)
        } catch {
            throw AIError.badResponse(error.localizedDescription)
        }
    }

    // Classifica uma fala/captura em UMA tarefa, encaixando em projeto existente.
    static func classifyTask(rawText: String, projects: [Project]) async throws -> ClassifiedTask {
        let projectList = projects.map { p in
            "- \"\(p.name)\" (área: \(p.area)\(p.detail.map { ", sobre: \($0)" } ?? ""))"
        }.joined(separator: "\n")
        let system = """
        Você é um assistente de organização pessoal em português brasileiro. Receberá um texto \
        falado (transcrição de voz, pode ter erros) e deve transformá-lo em UMA tarefa. \
        Retorne APENAS um JSON com:
        - "title": título curto, claro, verbo no infinitivo
        - "detail": detalhe adicional relevante, ou null
        - "area": "work" se for de trabalho, "personal" se for pessoal
        - "project": o NOME EXATO de um dos projetos existentes abaixo se a tarefa pertencer a ele, senão null
        - "priority": "low" | "medium" | "high" ou null (use pistas como "urgente", "quando der")

        Projetos existentes do usuário:
        \(projectList.isEmpty ? "(nenhum)" : projectList)
        """
        let content = try await chat(system: system, user: rawText)
        guard let data = content.data(using: .utf8) else {
            throw AIError.badResponse("conteúdo vazio")
        }
        do {
            return try JSONDecoder().decode(ClassifiedTask.self, from: data)
        } catch {
            throw AIError.badResponse(error.localizedDescription)
        }
    }

    // Transforma PRs e commits em narrativa de impacto para gestores
    // (estilo ghub.dev: "Turn Your GitHub PRs Into Promotions").
    static func generateDeliveryReport(mergedPRs: [String], openPRs: [String],
                                       pushCount: Int,
                                       completedTasks: [String] = []) async throws -> DeliveryReportResult {
        let system = """
        Você é um assistente de carreira para desenvolvedores, em português brasileiro. \
        Receberá os pull requests e a atividade recente do usuário no GitHub, além das tarefas \
        concluídas no app de organização pessoal dele, e deve transformar tudo em uma narrativa \
        de impacto voltada para gestores — clara, sem jargão técnico \
        desnecessário, destacando valor entregue (não tarefas). Retorne APENAS um JSON com:
        - "headline": uma frase forte resumindo o período (ex: "Entregou X melhorias de confiabilidade...")
        - "narrative": 1-2 parágrafos em tom profissional descrevendo o que foi entregue e o impacto
        - "highlights": 3-5 bullets curtos com as entregas mais relevantes, começando com verbo no passado
        Agrupe PRs relacionados em temas ao invés de listar um por um.
        """
        let user = """
        PRs merged (últimos 30 dias):
        \(mergedPRs.isEmpty ? "(nenhum)" : mergedPRs.map { "- \($0)" }.joined(separator: "\n"))

        PRs ainda abertos:
        \(openPRs.isEmpty ? "(nenhum)" : openPRs.map { "- \($0)" }.joined(separator: "\n"))

        Pushes nos últimos 14 dias: \(pushCount)

        Tarefas concluídas no app (últimos 30 dias):
        \(completedTasks.isEmpty ? "(nenhuma)" : completedTasks.map { "- \($0)" }.joined(separator: "\n"))
        """
        let content = try await chat(system: system, user: user)
        guard let data = content.data(using: .utf8) else {
            throw AIError.badResponse("conteúdo vazio")
        }
        do {
            return try JSONDecoder().decode(DeliveryReportResult.self, from: data)
        } catch {
            throw AIError.badResponse(error.localizedDescription)
        }
    }

    // Chamada chat/completions com response_format json_object.
    private static func chat(system: String, user: String) async throws -> String {
        let provider = activeProvider
        guard let key = KeychainHelper.read(account: provider.keychainAccount), !key.isEmpty else {
            throw AIError.missingKey(provider)
        }

        var request = URLRequest(url: endpoint(for: provider))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")

        var body: [String: Any] = [
            "model": provider.defaultModel,
            "response_format": ["type": "json_object"],
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user],
            ],
        ]
        // Modelos gpt-5.x só aceitam a temperature padrão.
        if provider != .openAI {
            body["temperature"] = 0.4
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let detail = String(data: data, encoding: .utf8) ?? "sem corpo"
            throw AIError.badResponse("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0): \(detail.prefix(300))")
        }

        struct ChatResponse: Codable {
            struct Choice: Codable {
                struct Message: Codable { var content: String }
                var message: Message
            }
            var choices: [Choice]
        }
        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let content = decoded.choices.first?.message.content else {
            throw AIError.badResponse("sem choices")
        }
        // Remove cercas de markdown caso o modelo ignore o response_format.
        return content
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
