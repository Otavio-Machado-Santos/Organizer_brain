# Caderno 📓

> Caderninho operacional pessoal — capture o que está na sua mente, organize o dia, acompanhe suas entregas no GitHub e feche o dia com uma revisão gerada por IA.

App **100% nativo** em Swift + SwiftUI para **macOS 14+** e **iOS 17+**, com persistência local (SwiftData) e zero dependências de terceiros.

![Plataforma](https://img.shields.io/badge/plataforma-macOS%2014%2B%20%7C%20iOS%2017%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![Licença](https://img.shields.io/badge/uso-pessoal-lightgrey)

---

## ✨ O que ele faz

- **Captura rápida** — anote qualquer coisa em segundos: campo fixo na sidebar (macOS), botão flutuante (iOS) ou direto da **barra de menu** do macOS, sem abrir o app.
- **Inbox com IA** — o que você capturou vira tarefas, notas, ideias e lembretes automaticamente; você só confirma.
- **Trabalho × Pessoal** — divisão clara em todas as telas.
- **Rotina** — planner de blocos recorrentes com visão dia/semana/mês e a atividade atual sempre visível na barra de menu.
- **Entregas (GitHub)** — inspirado no [ghub.dev](https://ghub.dev): pushes por dia, PRs abertos e merged, e um **Relatório de impacto gerado por IA** que transforma seus PRs em narrativa para gestores — pronto para colar na sua review.
- **Revisão Diária** — "fechar o dia" gera um resumo encorajador + sugestões para amanhã.
- **Relatórios** — KPIs, gráficos de atividade e ritmo de capturas (Swift Charts).
- **Tema** — acompanha o modo claro/escuro do macOS, com ajuste manual (Sistema / Claro / Escuro).

## 🚀 Instalação

Pré-requisitos: Xcode 15+ e [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
git clone https://github.com/Otavio-Machado-Santos/Organizer_brain.git
cd Organizer_brain
brew install xcodegen     # se ainda não tiver
xcodegen generate         # gera Caderno.xcodeproj a partir de project.yml
open Caderno.xcodeproj    # build & run no Xcode (My Mac ou simulador iOS)
```

Ou via linha de comando:

```bash
# macOS
xcodebuild -project Caderno.xcodeproj -scheme Caderno \
  -destination 'platform=macOS' build

# iOS (simulador)
xcodebuild -project Caderno.xcodeproj -scheme Caderno \
  -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO build
```

Para instalar no `/Applications` (build Release):

```bash
xcodebuild -project Caderno.xcodeproj -scheme Caderno -configuration Release \
  -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
codesign --force --deep -s - <caminho do Caderno.app gerado>
cp -R <caminho do Caderno.app gerado> /Applications/
```

## ⚙️ Configuração

Tudo em **Ajustes** (engrenagem na toolbar):

| Seção | O quê |
|---|---|
| **Aparência** | Tema Sistema / Claro / Escuro |
| **Provedor de IA** | OpenAI (`gpt-5.4-mini`), Groq (`gpt-oss-120b`) ou Google Gemini (`gemini-3.5-flash`) |
| **Chaves de API** | Coladas uma vez, guardadas no **Keychain** — nunca em arquivos |
| **GitHub** | Seu usuário + token opcional (para incluir repositórios privados na aba Entregas) |

## 🗺️ Telas

| Tela | O que faz |
|---|---|
| **Hoje** | Visão do dia: progresso, inbox, tarefas por área, em foco e capturas recentes |
| **Inbox** | Capturas aguardando processamento com IA |
| **Tarefas** | Filtros por área, status, prioridade e projeto |
| **Notas** | Lista + editor simples |
| **Rotina** | Planner de blocos com calendário dia/semana/mês |
| **Entregas** | Atividade do GitHub + relatório de impacto com IA |
| **Relatórios** | KPIs e gráficos do seu ritmo |
| **Revisão Diária** | Fechamento do dia gerado por IA |
| **Histórico** | Linha do tempo das revisões passadas |

## 🔒 Privacidade

- Todos os dados ficam **no seu dispositivo** (SwiftData local).
- Chaves de API e token do GitHub ficam no **Keychain** do sistema.
- As únicas chamadas de rede são para o provedor de IA que **você** configurar e para a API pública do GitHub.

## 🧱 Estrutura

```
project.yml                 # XcodeGen — target multiplataforma único
Caderno/
  CadernoApp.swift          # @main + ModelContainer + MenuBarExtra (macOS)
  Models/Models.swift       # Capture, TaskItem, Note, DailyReview, ScheduleBlock
  Services/                 # AIService, GitHubService, KeychainHelper
  Support/Theme.swift       # paleta "papel quente" claro/escuro + formatadores pt-BR
  Views/                    # uma view por tela + componentes compartilhados
```

> O `.xcodeproj` é gerado e não é versionado — sempre rode `xcodegen generate` após clonar.
