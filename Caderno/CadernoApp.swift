import SwiftUI
import SwiftData

@main
struct CadernoApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(
                for: Capture.self, TaskItem.self, Note.self, DailyReview.self, ScheduleBlock.self
            )
        } catch {
            fatalError("Não foi possível criar o ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
                .tint(Paper.accent)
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
        } label: {
            Label("Caderno", systemImage: "book.closed.fill")
        }
        .menuBarExtraStyle(.window)
        #endif
    }
}
