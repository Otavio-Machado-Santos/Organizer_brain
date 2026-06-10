# Caderno — Progresso da Execução

App nativo Swift/SwiftUI (macOS 14+ / iOS 17+), SwiftData, Swift Charts.
Gerado via XcodeGen (`xcodegen generate` a partir de `project.yml`).

## Checklist

- [x] Setup: git init, project.yml, estrutura de pastas
- [x] Theme (paleta papel/âmbar) + componentes compartilhados
- [x] Models SwiftData (Capture, TaskItem, Note, DailyReview, ScheduleBlock)
- [x] Services: KeychainHelper + AIService (OpenAI/Groq/Gemini)
- [x] RootView (NavigationSplitView macOS / TabView iOS) + Quick Capture
- [x] Tela 1: Hoje
- [x] Tela 2: Inbox (processar com IA)
- [x] Tela 3: Tarefas
- [x] Tela 4: Notas
- [x] Tela 5: Rotina (calendário dia/semana/mês + lista + sheet de bloco)
- [x] Tela 6: Relatórios (Swift Charts)
- [x] Tela 7: Revisão Diária
- [x] Tela 8: Histórico
- [x] Settings (API keys no Keychain)
- [x] MenuBarExtra macOS (atividade atual da rotina) — dor explícita do usuário
- [x] Ícone do app (caderninho âmbar, gerado via CoreGraphics)
- [x] Build macOS passa (`xcodebuild`) — **BUILD SUCCEEDED**
- [x] App macOS lançado e verificado visualmente (screenshot ok)
- [x] README
- [x] Build iOS passa — **BUILD SUCCEEDED** (simulador iPhone 17)
- [x] App iOS instalado, lançado e verificado visualmente no simulador (screenshot ok)
- [x] Commit checkpoint 1

## Decisões

- Modelo `Task` renomeado para `TaskItem` (colisão com `_Concurrency.Task`).
- Target multiplataforma único com `supportedDestinations`.
- Arrays persistidos como JSON string com computed properties tipadas.
- AIService com provedores OpenAI (padrão), Groq e Google Gemini; chaves no Keychain.
- Prioridade macOS (palavra final do usuário: "sera um app para macos"); iOS validado em seguida.

## Execução concluída ✅

Plano executado de ponta a ponta em 2026-06-10. Builds macOS e iOS verdes,
ambos os apps lançados e verificados visualmente.

### Próximos passos sugeridos (fora do escopo desta execução)
- Captura por áudio (SFSpeechRecognizer ou Whisper via Groq) — o modelo
  `Capture` já tem `type: "audio"` previsto.
- Atalho global de captura no macOS (hotkey).
- Integrações externas (calendário, Slack etc.), mencionadas como "mais pra frente".
