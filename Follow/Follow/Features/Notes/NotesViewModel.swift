import SwiftUI
import Combine
import UniformTypeIdentifiers

// MARK: - Notes View Model
@MainActor
class NotesViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var searchText = ""
    @Published var groupedNotes: [NotesGroup] = []

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private let persistenceController = PersistenceController.shared

    // MARK: - Initialization
    init() {
        setupBindings()
        fetchNotes()
    }

    private func setupBindings() {
        $searchText
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.fetchNotes()
            }
            .store(in: &cancellables)
    }

    // MARK: - Data Fetching
    func fetchNotes() {
        let allNotes = persistenceController.fetchNotes(searchText: searchText)

        // Group notes by book
        let grouped = Dictionary(grouping: allNotes) { $0.bookID }

        groupedNotes = grouped.map { bookID, notes in
            let book = notes.first?.book
            return NotesGroup(bookID: bookID, book: book, notes: notes.sorted { $0.createdAt > $1.createdAt })
        }.sorted { ($0.book?.wrappedTitle ?? "") < ($1.book?.wrappedTitle ?? "") }
    }

    // MARK: - Actions
    func deleteNote(_ note: Note) {
        persistenceController.container.viewContext.delete(note)
        persistenceController.save()
        fetchNotes()
    }

    func copyNote(_ note: Note) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(note.content, forType: .string)
    }

    // MARK: - Export Notes
    func exportNotes(format: ExportFormat) {
        guard let data = persistenceController.exportNotes(format: format) else { return }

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
        fetchNotes()
    }

    // MARK: - Update Note
    func updateNote(_ note: Note, content: String) {
        note.updateContent(content)
        persistenceController.save()
        fetchNotes()
    }
}

// MARK: - Notes Group
struct NotesGroup: Identifiable {
    let id = UUID()
    let bookID: UUID
    let book: Book?
    let notes: [Note]
}

// MARK: - Export Format
enum ExportFormat {
    case markdown, pdf

    var fileExtension: String {
        switch self {
        case .markdown: return "md"
        case .pdf: return "pdf"
        }
    }
}
