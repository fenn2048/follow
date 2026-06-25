import SwiftUI
import CoreData
import UniformTypeIdentifiers

// MARK: - Notes View Model
@MainActor
class NotesViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var searchText = ""
    @Published var selectedBook: Book?
    @Published var showingExportSheet = false
    @Published var showingDeleteAlert = false
    @Published var noteToDelete: Note?
    @Published var editingNote: Note?

    // MARK: - Private Properties
    private let persistenceController = PersistenceController.shared

    // MARK: - Computed Properties
    var allNotes: [Note] {
        persistenceController.fetchAllNotes(searchText: searchText.isEmpty ? nil : searchText)
    }

    var groupedNotes: [NotesGroup] {
        let notes = allNotes
        let grouped = Dictionary(grouping: notes) { $0.bookID }

        return grouped.compactMap { bookID, notes in
            let book = notes.first?.book
            return NotesGroup(
                bookID: bookID,
                book: book,
                notes: notes.sorted { $0.createdAt > $1.createdAt }
            )
        }
        .sorted { group1, group2 in
            let date1 = group1.notes.first?.createdAt ?? .distantPast
            let date2 = group2.notes.first?.createdAt ?? .distantPast
            return date1 > date2
        }
    }

    // MARK: - Notes for Book
    func notesForBook(_ book: Book) -> [Note] {
        persistenceController.fetchNotes(for: book.id)
    }

    // MARK: - Edit Note
    func editNote(_ note: Note) {
        editingNote = note
    }

    // MARK: - Copy Note
    func copyNote(_ note: Note) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(note.content, forType: .string)
    }

    // MARK: - Delete Note
    func deleteNote(_ note: Note) {
        noteToDelete = note
        showingDeleteAlert = true
    }

    func confirmDelete() {
        guard let note = noteToDelete else { return }

        let context = persistenceController.container.viewContext
        context.delete(note)
        persistenceController.save()

        noteToDelete = nil
    }

    // MARK: - Export Notes
    func exportNotes(for book: Book? = nil, format: ExportFormat) {
        guard let data = persistenceController.exportNotes(
            for: book?.id,
            format: format
        ) else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [UTType(filenameExtension: format.fileExtension) ?? .data]
        panel.nameFieldStringValue = "notes_export.\(format.fileExtension)"
        panel.canCreateDirectories = true

        panel.begin { response in
            if response == .OK, let url = panel.url {
                try? data.write(to: url)
            }
        }
    }

    // MARK: - Create Note
    func createNote(for book: Book, content: String) {
        let context = persistenceController.container.viewContext
        _ = Note.create(in: context, bookID: book.id, content: content)
        persistenceController.save()
    }

    // MARK: - Update Note
    func updateNote(_ note: Note, content: String) {
        note.updateContent(content)
        persistenceController.save()
    }
}

// MARK: - Notes Group
struct NotesGroup: Identifiable {
    let id = UUID()
    let bookID: UUID
    let book: Book?
    let notes: [Note]
}

// MARK: - Note Detail View
struct NoteDetailView: View {
    let note: Note
    @ObservedObject var viewModel: NotesViewModel
    @State private var isEditing = false
    @State private var editedContent = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if let book = note.book {
                        Text(book.wrappedTitle)
                            .font(.headline)
                    }
                    Text(note.formattedDate)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Actions
                HStack(spacing: 12) {
                    Button(action: { viewModel.copyNote(note) }) {
                        Image(systemName: "doc.on.doc")
                    }
                    .buttonStyle(.plain)

                    Button(action: { isEditing.toggle() }) {
                        Image(systemName: isEditing ? "checkmark" : "pencil")
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.deleteNote(note) }) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.red)
                }
            }

            Divider()

            // Content
            if isEditing {
                TextEditor(text: $editedContent)
                    .font(.body)
                    .frame(minHeight: 200)
                    .onChange(of: editedContent) { newValue in
                        viewModel.updateNote(note, content: newValue)
                    }
            } else {
                Text(note.content)
                    .font(.body)
                    .textSelection(.enabled)
            }

            // Associated Highlight
            if let highlight = note.highlight {
                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Highlighted Text")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack {
                        Circle()
                            .fill(highlight.highlightColor.solidColor)
                            .frame(width: 12, height: 12)
                        Text(highlight.selectedText)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Spacer()
        }
        .padding()
        .onAppear {
            editedContent = note.content
        }
    }
}

// MARK: - Highlight Detail View
struct HighlightDetailView: View {
    let highlight: Highlight
    @State private var noteText = ""
    @State private var isAddingNote = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Highlight Info
            HStack {
                Circle()
                    .fill(highlight.highlightColor.solidColor)
                    .frame(width: 16, height: 16)

                Text(highlight.formattedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Button(action: { isAddingNote.toggle() }) {
                    Image(systemName: isAddingNote ? "checkmark" : "note.text.badge.plus")
                }
                .buttonStyle(.plain)
            }

            // Highlighted Text
            Text(highlight.selectedText)
                .font(.body)
                .padding()
                .background(highlight.highlightColor.color)
                .cornerRadius(8)

            // Note
            if isAddingNote {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Add Note")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    TextEditor(text: $noteText)
                        .font(.body)
                        .frame(minHeight: 100)
                        .border(Color.gray.opacity(0.3))

                    Button("Save Note") {
                        saveNote()
                        isAddingNote = false
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if let note = highlight.note, !note.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Note")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(note)
                        .font(.body)
                        .padding()
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(8)
                }
            }

            Spacer()
        }
        .padding()
        .onAppear {
            noteText = highlight.note ?? ""
        }
    }

    private func saveNote() {
        highlight.updateNote(noteText.isEmpty ? nil : noteText)
        PersistenceController.shared.save()
    }
}

// MARK: - Quick Note Sheet
struct QuickNoteSheet: View {
    let book: Book
    let selectedText: String?
    @ObservedObject var viewModel: NotesViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var noteContent = ""
    @State private var selectedColor: HighlightColor = .yellow

    var body: some View {
        VStack(spacing: 20) {
            Text("Add Note")
                .font(.headline)

            // Selected text preview
            if let text = selectedText {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Selected Text")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(text)
                        .font(.body)
                        .padding()
                        .background(selectedColor.color)
                        .cornerRadius(8)
                }
            }

            // Color picker
            if selectedText != nil {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Highlight Color")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    HStack(spacing: 12) {
                        ForEach(HighlightColor.allCases) { color in
                            Circle()
                                .fill(color.solidColor)
                                .frame(width: 32, height: 32)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: selectedColor == color ? 2 : 0)
                                )
                                .onTapGesture {
                                    selectedColor = color
                                }
                        }
                    }
                }
            }

            // Note input
            VStack(alignment: .leading, spacing: 8) {
                Text("Note")
                    .font(.caption)
                    .foregroundColor(.secondary)

                TextEditor(text: $noteContent)
                    .font(.body)
                    .frame(minHeight: 100)
                    .border(Color.gray.opacity(0.3))
            }

            // Buttons
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Save") {
                    save()
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(noteContent.isEmpty && selectedText == nil)
            }
        }
        .padding()
        .frame(width: 400)
    }

    private func save() {
        if let text = selectedText {
            // Create highlight
            let context = PersistenceController.shared.container.viewContext
            let highlight = Highlight.create(
                in: context,
                bookID: book.id,
                selectedText: text,
                note: noteContent.isEmpty ? nil : noteContent,
                colorIndex: selectedColor.rawValue,
                rangeStart: 0,
                rangeEnd: text.count
            )
            book.addHighlight(highlight)
        }

        if !noteContent.isEmpty {
            viewModel.createNote(for: book, content: noteContent)
        }

        PersistenceController.shared.save()
    }
}
