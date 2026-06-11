import SwiftUI
import SwiftData

enum AppSection: String, CaseIterable, Identifiable {
    case today, inbox, tasks, projects, notes, schedule, deliveries, reports, review, history

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Hoje"
        case .inbox: return "Inbox"
        case .tasks: return "Tarefas"
        case .projects: return "Projetos"
        case .notes: return "Notas"
        case .schedule: return "Rotina"
        case .deliveries: return "Entregas"
        case .reports: return "Relatórios"
        case .review: return "Revisão Diária"
        case .history: return "Histórico"
        }
    }

    var icon: String {
        switch self {
        case .today: return "sun.max"
        case .inbox: return "tray"
        case .tasks: return "checklist"
        case .projects: return "folder"
        case .notes: return "note.text"
        case .schedule: return "calendar"
        case .deliveries: return "shippingbox"
        case .reports: return "chart.bar"
        case .review: return "moon.stars"
        case .history: return "clock.arrow.circlepath"
        }
    }
}

struct RootView: View {
    @State private var selection: AppSection? = .today
    @State private var showSettings = false

    var body: some View {
        #if os(macOS)
        macBody
        #else
        iosBody
        #endif
    }

    @ViewBuilder
    private func detail(for section: AppSection) -> some View {
        switch section {
        case .today: TodayView()
        case .inbox: InboxView()
        case .tasks: TasksView()
        case .projects: ProjectsView()
        case .notes: NotesView()
        case .schedule: ScheduleView()
        case .deliveries: DeliveriesView()
        case .reports: ReportsView()
        case .review: ReviewView()
        case .history: HistoryView()
        }
    }

    // MARK: - macOS

    #if os(macOS)
    @Query(filter: #Predicate<Capture> { $0.status == "new" }) private var newCaptures: [Capture]

    private var macBody: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                List(selection: $selection) {
                    ForEach(AppSection.allCases) { section in
                        Label {
                            HStack {
                                Text(section.title)
                                if section == .inbox && !newCaptures.isEmpty {
                                    Spacer()
                                    Text("\(newCaptures.count)")
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Paper.accent.opacity(0.2), in: Capsule())
                                        .foregroundStyle(Paper.accentDark)
                                }
                            }
                        } icon: {
                            Image(systemName: section.icon)
                        }
                        .tag(section)
                    }
                }
                .listStyle(.sidebar)

                // Captura rápida sempre visível no rodapé da sidebar.
                QuickCaptureField()
                    .padding(10)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        } detail: {
            detail(for: selection ?? .today)
                .background(Paper.background)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showSettings = true
                } label: {
                    Label("Ajustes", systemImage: "gearshape")
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
    #endif

    // MARK: - iOS

    #if os(iOS)
    @State private var showCaptureSheet = false

    private var iosBody: some View {
        TabView {
            tab(.today)
            tab(.inbox)
            tab(.tasks)
            tab(.schedule)

            NavigationStack {
                MoreListView(showSettings: $showSettings)
                    .background(Paper.background)
            }
            .tabItem { Label("Mais", systemImage: "ellipsis.circle") }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                showCaptureSheet = true
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(Paper.accent, in: Circle())
                    .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 70)
        }
        .sheet(isPresented: $showCaptureSheet) {
            QuickCaptureSheet()
                .presentationDetents([.height(180)])
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private func tab(_ section: AppSection) -> some View {
        NavigationStack {
            detail(for: section)
                .background(Paper.background)
        }
        .tabItem { Label(section.title, systemImage: section.icon) }
    }
    #endif
}

#if os(iOS)
struct MoreListView: View {
    @Binding var showSettings: Bool

    var body: some View {
        List {
            ForEach([AppSection.projects, .notes, .deliveries, .reports, .review, .history]) { section in
                NavigationLink {
                    sectionView(section)
                        .background(Paper.background)
                } label: {
                    Label(section.title, systemImage: section.icon)
                }
            }
            Button {
                showSettings = true
            } label: {
                Label("Ajustes", systemImage: "gearshape")
            }
        }
        .navigationTitle("Mais")
    }

    @ViewBuilder
    private func sectionView(_ section: AppSection) -> some View {
        switch section {
        case .projects: ProjectsView()
        case .notes: NotesView()
        case .deliveries: DeliveriesView()
        case .reports: ReportsView()
        case .review: ReviewView()
        case .history: HistoryView()
        default: EmptyView()
        }
    }
}

struct QuickCaptureSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Captura rápida")
                .font(.paperHeadline)
            QuickCaptureField { dismiss() }
            Spacer()
        }
        .padding(20)
        .background(Paper.background)
    }
}
#endif
