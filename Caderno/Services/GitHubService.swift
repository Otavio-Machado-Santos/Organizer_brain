import Foundation

// Pull request vinda da Search API do GitHub.
struct GitHubPR: Identifiable, Decodable {
    var id: Int
    var title: String
    var htmlURL: String
    var repositoryURL: String
    var createdAt: Date
    var mergedAt: Date?

    var repoName: String {
        // repository_url termina em /repos/{owner}/{repo}
        repositoryURL.split(separator: "/").suffix(2).joined(separator: "/")
    }

    enum CodingKeys: String, CodingKey {
        case id, title
        case htmlURL = "html_url"
        case repositoryURL = "repository_url"
        case createdAt = "created_at"
        case pullRequest = "pull_request"
    }

    enum PRKeys: String, CodingKey {
        case mergedAt = "merged_at"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        htmlURL = try container.decode(String.self, forKey: .htmlURL)
        repositoryURL = try container.decode(String.self, forKey: .repositoryURL)
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        let pr = try? container.nestedContainer(keyedBy: PRKeys.self, forKey: .pullRequest)
        mergedAt = try? pr?.decodeIfPresent(Date.self, forKey: .mergedAt)
    }
}

// Resumo da atividade de entregas no GitHub.
struct GitHubActivity {
    var commitsByDay: [Date: Int]   // commits por dia (últimos 14 dias)
    var openPRs: [GitHubPR]
    var mergedPRs: [GitHubPR]       // merged nos últimos 30 dias

    var totalCommits: Int { commitsByDay.values.reduce(0, +) }
}

enum GitHubError: LocalizedError {
    case missingUser
    case badResponse(String)

    var errorDescription: String? {
        switch self {
        case .missingUser:
            return "Configure seu usuário do GitHub em Ajustes para ver suas entregas."
        case .badResponse(let detail):
            return "O GitHub retornou uma resposta inválida: \(detail)"
        }
    }
}

// Cliente direto via URLSession, mesmo estilo do AIService.
// Token (PAT) é opcional: sem ele só atividade pública aparece e o
// rate limit é menor.
struct GitHubService {
    static let tokenAccount = "GITHUB_TOKEN"

    static var username: String {
        get { UserDefaults.standard.string(forKey: "githubUser") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "githubUser") }
    }

    static func fetchActivity() async throws -> GitHubActivity {
        let user = username.trimmingCharacters(in: .whitespaces)
        guard !user.isEmpty else { throw GitHubError.missingUser }

        async let events = fetchEvents(user: user)
        async let prs = fetchPRs(user: user)
        return GitHubActivity(
            commitsByDay: commitsPerDay(events: try await events),
            openPRs: try await prs.filter { $0.mergedAt == nil },
            mergedPRs: try await prs.filter { $0.mergedAt != nil }
        )
    }

    // MARK: - Atividade por repositório (aba Projetos)

    struct RepoCommit: Identifiable, Decodable {
        var sha: String
        var commit: CommitDetail

        var id: String { sha }

        struct CommitDetail: Decodable {
            var message: String
            var author: CommitAuthor
        }
        struct CommitAuthor: Decodable {
            var date: Date
        }
    }

    struct RepoActivity {
        var commits: [RepoCommit]   // últimos 30 dias, do usuário
        var openPRs: [GitHubPR]
        var mergedPRs: [GitHubPR]
    }

    // Commits e PRs do usuário em um repo específico ("owner/repo"), 30 dias.
    static func fetchRepoActivity(repo: String) async throws -> RepoActivity {
        let user = username.trimmingCharacters(in: .whitespaces)
        guard !user.isEmpty else { throw GitHubError.missingUser }
        let since = ISO8601DateFormatter().string(from: Date().addingTimeInterval(-30 * 86400))

        async let commitsData = get(URL(string:
            "https://api.github.com/repos/\(repo)/commits?author=\(user)&since=\(since)&per_page=50")!)
        async let prs = fetchPRs(user: user, repo: repo)

        let commits = try decoder.decode([RepoCommit].self, from: try await commitsData)
        return RepoActivity(
            commits: commits,
            openPRs: try await prs.filter { $0.mergedAt == nil },
            mergedPRs: try await prs.filter { $0.mergedAt != nil }
        )
    }

    // MARK: - Eventos (commits)

    private struct Event: Decodable {
        var type: String
        var createdAt: Date
        var payload: Payload?

        struct Payload: Decodable {
            var size: Int?  // commits no push
        }

        enum CodingKeys: String, CodingKey {
            case type, payload
            case createdAt = "created_at"
        }
    }

    private static func fetchEvents(user: String) async throws -> [Event] {
        // Com token, /users/{user}/events inclui eventos privados do dono do token.
        var all: [Event] = []
        for page in 1...3 {
            let url = URL(string: "https://api.github.com/users/\(user)/events?per_page=100&page=\(page)")!
            let data = try await get(url)
            let events = try decoder.decode([Event].self, from: data)
            all.append(contentsOf: events)
            if events.count < 100 { break }
        }
        return all
    }

    private static func commitsPerDay(events: [Event]) -> [Date: Int] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -13, to: Date())!)
        var byDay: [Date: Int] = [:]
        // Inicializa os 14 dias com zero para o gráfico não ter buracos.
        for offset in 0..<14 {
            byDay[calendar.date(byAdding: .day, value: offset, to: start)!] = 0
        }
        for event in events where event.type == "PushEvent" && event.createdAt >= start {
            let day = calendar.startOfDay(for: event.createdAt)
            byDay[day, default: 0] += event.payload?.size ?? 1
        }
        return byDay
    }

    // MARK: - Pull requests

    private static func fetchPRs(user: String, repo: String? = nil) async throws -> [GitHubPR] {
        let since = ISO8601DateFormatter().string(from: Date().addingTimeInterval(-30 * 86400)).prefix(10)
        var query = "author:\(user) type:pr created:>=\(since)"
        if let repo { query += " repo:\(repo)" }
        var components = URLComponents(string: "https://api.github.com/search/issues")!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "sort", value: "created"),
            URLQueryItem(name: "order", value: "desc"),
            URLQueryItem(name: "per_page", value: "50"),
        ]
        let data = try await get(components.url!)
        struct SearchResult: Decodable { var items: [GitHubPR] }
        return try decoder.decode(SearchResult.self, from: data).items
    }

    // MARK: - HTTP

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    private static func get(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        if let token = KeychainHelper.read(account: tokenAccount), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let detail = String(data: data, encoding: .utf8) ?? "sem corpo"
            throw GitHubError.badResponse("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0): \(detail.prefix(200))")
        }
        return data
    }
}
