import SwiftUI
import CoreData

// MARK: - Notes List View
struct NotesListView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel = NotesViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            // Content
            if viewModel.groupedNotes.isEmpty {
                emptyState
            } else {
                notesList
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .sheet(isPresented: $viewModel.showingExportSheet) {
            ExportOptionsSheet(viewModel: viewModel)
        }
    }

    // MARK: - Header
    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Notes")
                    .font(.title2)
                    .fontWeight(.bold)

                Spacer()

                // Export Button
                Button(action: { viewModel.showingExportSheet = true }) {
                    Image(systemName: "square.and.arrow.up")
                }
                .buttonStyle(.plain)
                .disabled(viewModel.allNotes.isEmpty)
            }

            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search notes...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .padding()
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "note.text")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No Notes Yet")
                .font(.title2)
                .fontWeight(.medium)

            Text("Highlight text while reading to add notes")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Notes List
    private var notesList: some View {
        List {
            ForEach(viewModel.groupedNotes, id: \.bookID) { group in
                Section {
                    ForEach(group.notes) { note in
                        NoteRowView(note: note)
                            .contextMenu {
                                noteContextMenu(note)
                            }
                    }
                } header: {
                    BookSectionHeader(book: group.book)
                }
            }
        }
        .listStyle(.sidebar)
    }

    // MARK: - Context Menu
    private func noteContextMenu(_ note: Note) -> some View {
        Group {
            Button(action: { viewModel.editNote(note) }) {
                Label("Edit", systemImage: "pencil")
            }

            Button(action: { viewModel.copyNote(note) }) {
                Label("Copy", systemImage: "doc.on.doc")
            }

            Divider()

            Button(action: { viewModel.deleteNote(note) }) {
                Label("Delete", systemImage: "trash")
            }
            .foregroundColor(.red)
        }
    }
}

// MARK: - Book Section Header
struct BookSectionHeader: View {
    let book: Book?

    var body: some View {
        HStack {
            if let book = book {
                // Book cover thumbnail
                if let coverImage = book.coverImage {
                    coverImage
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 24, height: 32)
                        .cornerRadius(4)
                } else {
                    Image(systemName: book.wrappedFormat.icon)
                        .frame(width: 24, height: 32)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(book.wrappedTitle)
                        .font(.headline)
                    Text(book.wrappedAuthor)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Unknown Book")
                    .font(.headline)
            }

            Spacer()
        }
    }
}

// MARK: - Note Row View
struct NoteRowView: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Date
            Text(note.formattedDate)
                .font(.caption)
                .foregroundColor(.secondary)

            // Content
            Text(note.previewContent)
                .font(.body)
                .lineLimit(4)

            // Associated highlight if exists
            if let highlight = note.highlight {
                HStack {
                    Circle()
                        .fill(highlight.highlightColor.solidColor)
                        .frame(width: 8, height: 8)
                    Text(highlight.previewText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Export Options Sheet
struct ExportOptionsSheet: View {
    @ObservedObject var viewModel: NotesViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Export Notes")
                .font(.headline)

            Text("Choose export format")
                .font(.subheadline)
                .foregroundColor(.secondary)

            VStack(spacing: 12) {
                // Export All Notes
                Button(action: {
                    viewModel.exportNotes(format: .markdown)
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "doc.text")
                            .frame(width: 24)
                        VStack(alignment: .leading) {
                            Text("Export All as Markdown")
                                .font(.body)
                            Text("\(viewModel.allNotes.count) notes")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    .background(Color(NSColor.controlBackgroundColor))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)

                // Export Current Book
                if let selectedBook = viewModel.selectedBook {
                    Button(action: {
                        viewModel.exportNotes(for: selectedBook, format: .markdown)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "book")
                                .frame(width: 24)
                            VStack(alignment: .leading) {
                                Text("Export \(selectedBook.wrappedTitle) Notes")
                                    .font(.body)
                                Text("\(viewModel.notesForBook(selectedBook).count) notes")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding()
                        .background(Color(NSColor.controlBackgroundColor))
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(width: 400)
    }
}

// MARK: - Note Extension
extension Note {
    var highlight: Highlight? {
        // Find associated highlight if exists
        guard let context = managedObjectContext else { return nil }
        let request: NSFetchRequest<Highlight> = Highlight.fetchRequest()
        request.predicate = NSPredicate(format: "bookID == %@ AND note == %@", bookID as CVarArg, content)
        return try? context.fetch(request).first
    }
}
