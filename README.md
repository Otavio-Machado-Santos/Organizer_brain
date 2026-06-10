# Caderno 📓

Caderninho operacional pessoal — captura, organização e revisão do dia a dia, com divisão clara entre **trabalho** e **pessoal**. App nativo Swift + SwiftUI (macOS 14+ / iOS 17+), persistência local com SwiftData, gráficos com Swift Charts. Zero dependências de terceiros.

## Como rodar

```bash
brew install xcodegen   # se ainda não tiver
xcodegen generate       # gera Caderno.xcodeproj a partir de project.yml
open Caderno.xcodeproj  # build & run no Xcode (destino: My Mac ou simulador iOS)
```

Ou via CLI (macOS):

```bash
xcodebuild -project Caderno.xcodeproj -scheme Caderno -destination 'platform=macOS' build
```

## Telas

| Tela | O que faz |
|---|---|
| **Hoje** | Cabeçalho com a data em pt-BR, 4 cards (Progresso, Inbox, Trabalho, Pessoal), Em Foco, Próximas e Capturas Recentes |
| **Inbox** | Capturas aguardando processamento; botão **Processar com IA** extrai tarefas/notas/ideias/lembretes, você confirma o que salvar |
| **Tarefas** | Filtro Trabalho/Pessoal/Todas, agrupado por status, prioridade e projeto, formulário completo |
| **Notas** | Lista + editor com título, corpo e área |
| **Rotina** | Planner com Calendário/Lista × Dia/Semana/Mês, blocos coloridos recorrentes ou avulsos, linha vermelha do horário atual |
| **Relatórios** | KPIs (concluídas, taxa, sequência, média), gráficos de atividade, donut por área, projetos em destaque, ritmo de capturas |
| **Revisão Diária** | "Fechar o dia" gera resumo encorajador + sugestões para amanhã via IA; salva no histórico |
| **Histórico** | Linha do tempo das revisões passadas |

## Captura rápida

- **macOS**: campo "O que está na sua mente?" fixo no rodapé da sidebar.
- **macOS (barra de menu)**: ícone 📕 na barra de menu mostra **a atividade da rotina de agora**, a próxima, tarefas em foco e captura rápida — sem abrir o app.
- **iOS**: botão flutuante "+" no canto inferior direito.

## IA

Configure em **Ajustes** (engrenagem na toolbar). Provedores suportados (chaves guardadas no Keychain):

- **OpenAI** (`gpt-4o-mini`, padrão)
- **Groq** (`llama-3.1-8b-instant`)
- **Google Gemini** (`gemini-1.5-flash`, via endpoint compatível com OpenAI)

Tudo via `URLSession` direto, `response_format: json_object`, prompts em português.

## Estrutura

```
project.yml                 # XcodeGen — target multiplataforma único
Caderno/
  CadernoApp.swift          # @main + ModelContainer + MenuBarExtra (macOS)
  Models/Models.swift       # Capture, TaskItem, Note, DailyReview, ScheduleBlock
  Services/                 # AIService (URLSession) + KeychainHelper
  Support/Theme.swift       # paleta papel/âmbar + formatadores pt-BR
  Views/                    # uma view por tela + componentes compartilhados
```

> `Task` do spec virou `TaskItem` para não colidir com `_Concurrency.Task`.
