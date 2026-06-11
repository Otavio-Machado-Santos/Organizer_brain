#if os(macOS)
import AppKit
import AVFoundation
import Carbon.HIToolbox
import Speech
import SwiftData
import SwiftUI

// Captura por voz global: ⌃⌥M abre um painel flutuante, transcreve a fala
// em pt-BR (Speech framework, no dispositivo quando possível) e, após ~2s de
// silêncio, cria a tarefa classificada pela IA (projeto, área, prioridade).
@MainActor
final class VoiceCaptureController: NSObject, ObservableObject {
    static let shared = VoiceCaptureController()

    enum Phase: Equatable {
        case idle, listening, classifying
        case done(String)       // resumo da tarefa criada
        case failed(String)
    }

    @Published var phase: Phase = .idle
    @Published var transcript = ""

    var container: ModelContainer?

    private var panel: NSPanel?
    private let audioEngine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "pt-BR"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var silenceTimer: Timer?
    private var hotKeyRef: EventHotKeyRef?

    // MARK: - Hotkey global (⌃⌥M)

    // RegisterEventHotKey funciona globalmente sem permissão de Acessibilidade
    // (NSEvent monitors exigiam, e a assinatura adhoc muda a cada build,
    // invalidando a permissão). A tecla fn é interceptada pelo sistema
    // (ditado, troca de idioma), então o atalho é ⌃⌥M.
    func installHotkey() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            Task { @MainActor in VoiceCaptureController.shared.toggle() }
            return noErr
        }, 1, &eventType, nil, nil)

        let hotKeyID = EventHotKeyID(signature: OSType(0x43_44_4E_4F), id: 1) // "CDNO"
        RegisterEventHotKey(
            UInt32(kVK_ANSI_M),
            UInt32(controlKey | optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    func toggle() {
        switch phase {
        case .listening: finishListening()
        case .classifying: break
        default: start()
        }
    }

    // MARK: - Ciclo de escuta

    func start() {
        transcript = ""
        phase = .listening
        showPanel()

        SFSpeechRecognizer.requestAuthorization { [weak self] auth in
            Task { @MainActor in
                guard auth == .authorized else {
                    self?.fail("Permita o Reconhecimento de Fala em Ajustes do Sistema → Privacidade.")
                    return
                }
                AVCaptureDevice.requestAccess(for: .audio) { granted in
                    Task { @MainActor in
                        guard granted else {
                            self?.fail("Permita o acesso ao Microfone em Ajustes do Sistema → Privacidade.")
                            return
                        }
                        self?.beginRecognition()
                    }
                }
            }
        }
    }

    private func beginRecognition() {
        guard let recognizer, recognizer.isAvailable else {
            fail("Reconhecimento de fala indisponível para pt-BR neste Mac.")
            return
        }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        self.request = request

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else {
            fail("Nenhum microfone disponível.")
            return
        }
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        do {
            audioEngine.prepare()
            try audioEngine.start()
        } catch {
            fail("Não consegui iniciar o microfone: \(error.localizedDescription)")
            return
        }

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self, self.phase == .listening else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                    self.restartSilenceTimer()
                }
                if error != nil, self.transcript.isEmpty {
                    self.fail("Não entendi nada — tente de novo com ⌃⌥M.")
                }
            }
        }
        // Se a pessoa não falar nada em 8s, encerra.
        restartSilenceTimer(seconds: 8)
    }

    private func restartSilenceTimer(seconds: TimeInterval = 2.0) {
        silenceTimer?.invalidate()
        silenceTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: false) { _ in
            Task { @MainActor in VoiceCaptureController.shared.finishListening() }
        }
    }

    private func stopAudio() {
        silenceTimer?.invalidate()
        silenceTimer = nil
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        request = nil
    }

    func finishListening() {
        guard phase == .listening else { return }
        stopAudio()
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            fail("Não captei sua fala — tente de novo com ⌃⌥M.")
            return
        }
        phase = .classifying
        Task { await createTask(from: text) }
    }

    // MARK: - Criação da tarefa

    private func createTask(from text: String) async {
        guard let container else {
            fail("Banco de dados indisponível.")
            return
        }
        // mainContext, não um ModelContext descartável: salvar num contexto
        // paralelo e deixá-lo morrer crashava as views @Query no próximo
        // clique (EXC_BAD_ACCESS no executor do contexto desalocado).
        let context = container.mainContext
        let capture = Capture(rawText: text, type: "audio", source: "voz (⌃⌥M)")
        context.insert(capture)

        var classified: ClassifiedTask?
        let projects = (try? context.fetch(FetchDescriptor<Project>())) ?? []
        do {
            classified = try await AIService.classifyTask(rawText: text, projects: projects)
        } catch {
            classified = nil   // sem IA, a tarefa ainda é criada com o texto cru
        }

        // Só aceita projeto que realmente existe (a IA pode inventar).
        var projectName = classified?.project
        if let name = projectName, !projects.contains(where: { $0.name == name }) {
            projectName = nil
        }

        let task = TaskItem(
            title: classified?.title ?? text,
            area: classified?.area ?? "work",
            status: "todo",
            priority: classified?.priority,
            project: projectName,
            sourceCaptureId: capture.id
        )
        context.insert(task)
        capture.status = "confirmed"
        capture.processedAt = Date()
        try? context.save()

        var summary = "“\(task.title)”"
        if let projectName { summary += " · \(projectName)" }
        summary += task.area == "work" ? " · Trabalho" : " · Pessoal"
        if classified == nil { summary += " (IA indisponível — salvei o texto como tarefa)" }
        phase = .done(summary)

        // Fecha o painel sozinho depois de mostrar o resultado.
        try? await _Concurrency.Task.sleep(for: .seconds(2.5))
        if case .done = phase { closePanel() }
    }

    private func fail(_ message: String) {
        stopAudio()
        phase = .failed(message)
    }

    // MARK: - Painel flutuante

    private func showPanel() {
        if panel == nil {
            let hosting = NSHostingController(rootView: VoiceCapturePanelView())
            let panel = NSPanel(contentViewController: hosting)
            panel.styleMask = [.nonactivatingPanel, .titled, .fullSizeContentView]
            panel.titleVisibility = .hidden
            panel.titlebarAppearsTransparent = true
            panel.level = .floating
            panel.isMovableByWindowBackground = true
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.setContentSize(NSSize(width: 380, height: 150))
            self.panel = panel
        }
        if let screen = NSScreen.main, let panel {
            let frame = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(
                x: frame.midX - panel.frame.width / 2,
                y: frame.maxY - panel.frame.height - 60
            ))
        }
        panel?.orderFrontRegardless()
    }

    func closePanel() {
        stopAudio()
        phase = .idle
        panel?.orderOut(nil)
    }
}

// Conteúdo do painel flutuante de captura por voz.
struct VoiceCapturePanelView: View {
    @ObservedObject private var controller = VoiceCaptureController.shared

    var body: some View {
        VStack(spacing: 10) {
            switch controller.phase {
            case .idle:
                EmptyView()
            case .listening:
                Label("Ouvindo… (pare de falar para criar a tarefa)", systemImage: "mic.fill")
                    .font(.headline)
                    .foregroundStyle(Paper.priorityHigh)
                    .symbolEffect(.pulse)
                Text(controller.transcript.isEmpty ? "Fale a sua tarefa…" : controller.transcript)
                    .font(.callout)
                    .foregroundStyle(controller.transcript.isEmpty ? Paper.inkSecondary : Paper.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(3)
            case .classifying:
                ProgressView("Classificando com IA…")
                    .font(.callout)
            case .done(let summary):
                Label("Tarefa criada", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Paper.work)
                Text(summary)
                    .font(.callout)
                    .foregroundStyle(Paper.ink)
                    .lineLimit(3)
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(Paper.priorityHigh)
                Button("Fechar") { controller.closePanel() }
            }
        }
        .padding(16)
        .frame(width: 380, height: 150)
        .background(Paper.card)
    }
}
#endif
