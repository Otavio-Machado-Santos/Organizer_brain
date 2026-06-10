import SwiftUI
import SwiftData

struct NotesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Note.updatedAt, order: .reverse) private var notes: [Note]

    @State private var editingNote: Note?
    @State private var showNewNote = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Notas")
                    .font(.paperTitle)
                    .foregroundStyle(Paper.ink)

                if notes.isEmpty {
                    EmptyStateView(icon: "note.text", message: "Nenhuma nota ainda. Crie a primeira!")
                } else {
                    ForEach(notes) { note in
                        Button {
                            editingNote = note
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(note.title)
                                    .font(.paperHeadline)
                                    .foregroundStyle(Paper.ink)
                                if !note.body.isEmpty {
                                    Text(note.body)
                                        .lineLimit(2)
                                        .font(.callout)
                                        .foregroundStyle(Paper.inkSecondary)
                                }
                                HStack {
                                    AreaBadge(area: note.area)
                                    Spacer()
                                    Text(PTBR.mediumDate(note.updatedAt))
                                        .font(.caption2)
                                        .foregroundStyle(Paper.inkSecondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .paperCard()
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Excluir", role: .destructive) {
                                withAnimation { context.delete(note) }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(Paper.background)
        .navigationTitle("Notas")
        .overlay(alignment: .bottomTrailing) {
            Button {
                showNewNote = true
            } label: {
                Image(systemName: "plus")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Paper.accent, in: Circle())
                    .shadow(color: .black.opacity(0.18), radius: 5, y: 2)
            }
            .buttonStyle(.plain)
            .padding(20)
        }
        .sheet(item: $editingNote) { note in
            NoteEditorSheet(note: note)
        }
        .sheet(isPresented: $showNewNote) {
            NoteEditorSheet(note: nil)
        }
        .animation(.spring(duration: 0.3), value: notes.count)
    }
}

struct NoteEditorSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let note: Note?

    @State private var title = ""
    @State private var bodyText = ""
    @State private var area = "personal"

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Título", text: $title)
                    .font(.paperTitle2)
                    .textFieldStyle(.plain)

                Picker("Área", selection: $area) {
                    Text("Trabalho").tag("work")
                    Text("Pessoal").tag("personal")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 260)

                TextEditor(text: $bodyText)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Paper.card, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Paper.line, lineWidth: 1))
            }
            .padding(20)
            .background(Paper.background)
            .navigationTitle(note == nil ? "Nova nota" : "Editar nota")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .onAppear {
            guard let note else { return }
            title = note.title
            bodyText = note.body
            area = note.area
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 420)
        #endif
    }

    private func save() {
        if let note {
            note.title = title
            note.body = bodyText
            note.area = area
            note.updatedAt = Date()
        } else {
            context.insert(Note(title: title, body: bodyText, area: area))
        }
        dismiss()
    }
}
