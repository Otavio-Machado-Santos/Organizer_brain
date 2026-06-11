import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("themeMode") private var themeModeRaw = ThemeMode.system.rawValue

    @State private var provider = AIService.activeProvider
    @State private var openAIKey = ""
    @State private var groqKey = ""
    @State private var googleKey = ""
    @State private var githubUser = ""
    @State private var githubToken = ""
    @State private var savedMessage = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Aparência") {
                    Picker("Tema", selection: $themeModeRaw) {
                        ForEach(ThemeMode.allCases) { mode in
                            Text(mode.displayName).tag(mode.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text("Sistema segue o modo claro/escuro do macOS.")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }

                Section("Provedor de IA") {
                    Picker("Provedor ativo", selection: $provider) {
                        ForEach(AIProvider.allCases) { p in
                            Text(p.displayName).tag(p)
                        }
                    }
                    Text("Modelo: \(provider.defaultModel)")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }

                Section("Chaves de API (armazenadas no Keychain)") {
                    SecureField("OPENAI_API_KEY", text: $openAIKey)
                    SecureField("GROQ_API_KEY", text: $groqKey)
                    SecureField("GOOGLE_API_KEY", text: $googleKey)
                }

                Section("GitHub (aba Entregas)") {
                    TextField("Usuário (ex: Otavio-Machado-Santos)", text: $githubUser)
                        .autocorrectionDisabled()
                    SecureField("Token (opcional, para repos privados)", text: $githubToken)
                    Text("Sem token só a atividade pública aparece.")
                        .font(.caption)
                        .foregroundStyle(Paper.inkSecondary)
                }

                Section {
                    Button("Salvar") { save() }
                        .buttonStyle(.borderedProminent)
                        .tint(Paper.accent)
                    if savedMessage {
                        Label("Configurações salvas", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Paper.work)
                            .font(.caption)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Ajustes")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { dismiss() }
                }
            }
        }
        .onAppear(perform: load)
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 380)
        #endif
    }

    private func load() {
        openAIKey = KeychainHelper.read(account: AIProvider.openAI.keychainAccount) ?? ""
        groqKey = KeychainHelper.read(account: AIProvider.groq.keychainAccount) ?? ""
        googleKey = KeychainHelper.read(account: AIProvider.google.keychainAccount) ?? ""
        githubUser = GitHubService.username
        githubToken = KeychainHelper.read(account: GitHubService.tokenAccount) ?? ""
    }

    private func save() {
        AIService.activeProvider = provider
        KeychainHelper.save(openAIKey, account: AIProvider.openAI.keychainAccount)
        KeychainHelper.save(groqKey, account: AIProvider.groq.keychainAccount)
        KeychainHelper.save(googleKey, account: AIProvider.google.keychainAccount)
        GitHubService.username = githubUser.trimmingCharacters(in: .whitespaces)
        KeychainHelper.save(githubToken, account: GitHubService.tokenAccount)
        withAnimation { savedMessage = true }
    }
}
