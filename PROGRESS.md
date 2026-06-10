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
- [ ] Build iOS passa (aguardando download da plataforma iOS do Xcode 26.5 — em andamento)
- [x] Commit checkpoint 1

## Decisões

- Modelo `Task` renomeado para `TaskItem` (colisão com `_Concurrency.Task`).
- Target multiplataforma único com `supportedDestinations`.
- Arrays persistidos como JSON string com computed properties tipadas.
- AIService com provedores OpenAI (padrão), Groq e Google Gemini; chaves no Keychain.
- Prioridade macOS (palavra final do usuário: "sera um app para macos"); iOS validado em seguida.

## Pendência ativa

- `xcodebuild -downloadPlatform iOS` rodando em background; ao concluir,
  compilar com `-destination 'platform=iOS Simulator,name=iPhone 17'` e corrigir
  eventuais erros de plataforma (#if os(iOS)).
