# Caderno — Progresso da Execução

App nativo Swift/SwiftUI (macOS 14+ / iOS 17+), SwiftData, Swift Charts.
Gerado via XcodeGen (`xcodegen generate` a partir de `project.yml`).

## Checklist

- [x] Setup: git init, project.yml, estrutura de pastas
- [ ] Theme (paleta papel/âmbar) + componentes compartilhados
- [ ] Models SwiftData (Capture, TaskItem, Note, DailyReview, ScheduleBlock)
- [ ] Services: KeychainHelper + AIService (OpenAI/Groq/Gemini)
- [ ] RootView (NavigationSplitView macOS / TabView iOS) + Quick Capture
- [ ] Tela 1: Hoje
- [ ] Tela 2: Inbox (processar com IA)
- [ ] Tela 3: Tarefas
- [ ] Tela 4: Notas
- [ ] Tela 5: Rotina (calendário dia/semana/mês + lista + sheet de bloco)
- [ ] Tela 6: Relatórios (Swift Charts)
- [ ] Tela 7: Revisão Diária
- [ ] Tela 8: Histórico
- [ ] Settings (API keys no Keychain)
- [ ] MenuBarExtra macOS (atividade atual da rotina) — dor explícita do usuário
- [ ] Build macOS passa (`xcodebuild`)
- [ ] Build iOS passa (simulador)
- [ ] Commit final

## Decisões

- Modelo `Task` renomeado para `TaskItem` (colisão com `_Concurrency.Task`).
- Target multiplataforma único com `supportedDestinations`.
- Arrays persistidos como JSON string com computed properties tipadas.
- AIService com provedores OpenAI (padrão), Groq e Google Gemini; chaves no Keychain.
