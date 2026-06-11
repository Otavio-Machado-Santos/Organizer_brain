import SwiftUI
import SwiftData

// Painel de entregas extraído do GitHub: commits por dia,
// PRs abertos e merged — para ver o que está sendo entregue.
struct DeliveriesView: View {
    @Query private var tasks: [TaskItem]
    @State private var activity: GitHubActivity?
    @State private var isLoading = false
    @State private var errorMessage: String?

    @State private var report: DeliveryReportResult?
    @State private var isGeneratingReport = false
    @State private var reportError: String?
    @State private var reportCopied = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if let error = errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                        .foregroundStyle(Paper.priorityHigh)
                        .paperCard()
                } else if let activity {
                    summaryCards(activity)
                    reportSection(activity)
                    commitChart(activity)
                    prList("PRs abertos", prs: activity.openPRs, icon: "arrow.triangle.pull")
                    prList("PRs merged (30 dias)", prs: activity.mergedPRs, icon: "checkmark.seal")
                } else if !isLoading {
                    EmptyStateView(
                        icon: "shippingbox",
                        message: "Configure seu usuário do GitHub em Ajustes e toque em atualizar para ver suas entregas."
                    )
                }

                if isLoading {
                    ProgressView("Buscando no GitHub…")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Entregas")
        .task { await load() }
        .refreshable { await load() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Entregas")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)
                Text(GitHubService.username.isEmpty
                     ? "Nenhum usuário configurado"
                     : "@\(GitHubService.username) no GitHub")
                    .font(.caption)
                    .foregroundStyle(Paper.inkSecondary)
            }
            Spacer()
            Button {
                Task { await load() }
            } label: {
                Label("Atualizar", systemImage: "arrow.clockwise")
            }
            .disabled(isLoading)
        }
    }

    private func summaryCards(_ activity: GitHubActivity) -> some View {
        HStack(spacing: 12) {
            metricCard(value: "\(activity.totalCommits)", label: "Pushes\n14 dias", color: Paper.work)
            metricCard(value: "\(activity.openPRs.count)", label: "PRs\nabertos", color: Paper.accent)
            metricCard(value: "\(activity.mergedPRs.count)", label: "PRs merged\n30 dias", color: Paper.personal)
        }
    }

    private func metricCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(.title, design: .serif).weight(.bold))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(Paper.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .paperCard()
    }

    // Relatório narrativo de impacto gerado por IA (estilo ghub.dev).
    private func reportSection(_ activity: GitHubActivity) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Relatório de impacto", systemImage: "sparkles")
                    .font(.paperHeadline)
                    .foregroundStyle(Paper.ink)
                Spacer()
                if report != nil {
                    Button {
                        copyReport()
                    } label: {
                        Label(reportCopied ? "Copiado" : "Copiar", systemImage: reportCopied ? "checkmark" : "doc.on.doc")
                            .font(.caption)
                    }
                }
                Button {
                    Task { await generateReport(activity) }
                } label: {
                    Label(report == nil ? "Gerar com IA" : "Gerar de novo", systemImage: "wand.and.stars")
                        .font(.caption)
                }
                .disabled(isGeneratingReport)
            }

            if isGeneratingReport {
                ProgressView("Escrevendo sua narrativa de entregas…")
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            } else if let reportError {
                Label(reportError, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(Paper.priorityHigh)
            } else if let report {
                VStack(alignment: .leading, spacing: 8) {
                    Text(report.headline)
                        .font(.paperHeadline)
                        .foregroundStyle(Paper.accentDark)
                    Text(report.narrative)
                        .font(.callout)
                        .foregroundStyle(Paper.ink)
                    ForEach(report.highlights, id: \.self) { highlight in
                        Label(highlight, systemImage: "checkmark.circle")
                            .font(.callout)
                            .foregroundStyle(Paper.ink)
                    }
                }
            } else {
                Text("Transforme seus PRs em uma narrativa de impacto para a sua review — pronta para colar no Notion.")
                    .font(.caption)
                    .foregroundStyle(Paper.inkSecondary)
            }
        }
        .paperCard()
    }

    private func generateReport(_ activity: GitHubActivity) async {
        isGeneratingReport = true
        reportError = nil
        reportCopied = false
        let cutoff = Date().addingTimeInterval(-30 * 86400)
        let completed = tasks
            .filter { $0.isDone && $0.updatedAt >= cutoff }
            .map { task in task.project.map { "\(task.title) [\($0)]" } ?? task.title }
        do {
            report = try await AIService.generateDeliveryReport(
                mergedPRs: activity.mergedPRs.map { "\($0.title) (\($0.repoName))" },
                openPRs: activity.openPRs.map { "\($0.title) (\($0.repoName))" },
                pushCount: activity.totalCommits,
                completedTasks: completed
            )
        } catch {
            reportError = error.localizedDescription
        }
        isGeneratingReport = false
    }

    private func copyReport() {
        guard let report else { return }
        let text = """
        \(report.headline)

        \(report.narrative)

        \(report.highlights.map { "• \($0)" }.joined(separator: "\n"))
        """
        #if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
        withAnimation { reportCopied = true }
    }

    private func commitChart(_ activity: GitHubActivity) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pushes por dia")
                .font(.paperHeadline)
                .foregroundStyle(Paper.ink)

            let days = activity.commitsByDay.keys.sorted()
            let maxCount = max(activity.commitsByDay.values.max() ?? 1, 1)

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(days, id: \.self) { day in
                    let count = activity.commitsByDay[day] ?? 0
                    VStack(spacing: 4) {
                        Text(count > 0 ? "\(count)" : " ")
                            .font(.caption2)
                            .foregroundStyle(Paper.inkSecondary)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(count > 0 ? Paper.work : Paper.line)
                            .frame(height: max(CGFloat(count) / CGFloat(maxCount) * 80, 4))
                        Text(dayLabel(day))
                            .font(.system(size: 9))
                            .foregroundStyle(Paper.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .paperCard()
    }

    private func prList(_ title: String, prs: [GitHubPR], icon: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.paperHeadline)
                .foregroundStyle(Paper.ink)

            if prs.isEmpty {
                Text("Nenhum PR no período.")
                    .font(.caption)
                    .foregroundStyle(Paper.inkSecondary)
            } else {
                ForEach(prs) { pr in
                    Link(destination: URL(string: pr.htmlURL)!) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pr.title)
                                .font(.callout)
                                .foregroundStyle(Paper.ink)
                                .lineLimit(2)
                            Text("\(pr.repoName) · \(PTBR.mediumDate(pr.mergedAt ?? pr.createdAt))")
                                .font(.caption2)
                                .foregroundStyle(Paper.inkSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    if pr.id != prs.last?.id {
                        Divider().overlay(Paper.line)
                    }
                }
            }
        }
        .paperCard()
    }

    private func dayLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = PTBR.locale
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    private func load() async {
        guard !GitHubService.username.isEmpty else {
            activity = nil
            errorMessage = nil
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            activity = try await GitHubService.fetchActivity()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
