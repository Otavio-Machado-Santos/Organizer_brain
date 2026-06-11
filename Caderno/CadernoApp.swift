import SwiftUI
import SwiftData

@main
struct CadernoApp: App {
    let container: ModelContainer

    @AppStorage("themeMode") private var themeModeRaw = ThemeMode.system.rawValue

    private var themeMode: ThemeMode { ThemeMode(rawValue: themeModeRaw) ?? .system }

    init() {
        do {
            container = try ModelContainer(
                for: Capture.self, TaskItem.self, Note.self, DailyReview.self,
                ScheduleBlock.self, Project.self
            )
        } catch {
            fatalError("Não foi possível criar o ModelContainer: \(error)")
        }
        #if os(macOS)
        VoiceCaptureController.shared.container = container
        VoiceCaptureController.shared.installHotkey()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
                .tint(Paper.accent)
                .preferredColorScheme(themeMode.colorScheme)
                #if os(macOS)
                .frame(minWidth: 900, minHeight: 600)
                #endif
        }

        #if os(macOS)
        // Dor central do usuário: ver na barra de menu qual atividade da
        // rotina deveria estar acontecendo agora.
        MenuBarExtra {
            MenuBarView()
                .modelContainer(container)
                .preferredColorScheme(themeMode.colorScheme)
        } label: {
            Label("Caderno", systemImage: "book.closed.fill")
        }
        .menuBarExtraStyle(.window)
        #endif
    }
}
