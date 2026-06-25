import SwiftUI

// MARK: - Notes List View
struct NotesListView: View {
    @StateObject private var viewModel = NotesViewModel()
    @State private var selectedNote: Note?

    var body: some View {
        NavigationView {
            // Sidebar: Note Groups (by Book)
            VStack(spacing: 0) {
                // Search Header
                searchHeader

                List(viewModel.groupedNotes, selection: $selectedNote) { group in
                    Section(header: Text(group.book?.wrappedTitle ?? "General Notes")) {
                        ForEach(group.notes) { note in
                            NoteRow(note: note)
                                .tag(note)
                        }
                    }
                }
                .listStyle(.sidebar)
            }
            .frame(minWidth: 300)
            .background(Color.followSurface)

            // Detail View
            if let note = selectedNote {
                NoteDetailView(note: note, viewModel: viewModel)
            } else {
                EmptyStateView.emptyNotes()
            }
        }
        .background(Color.followBackground)
        .navigationTitle("Notes & Highlights")
        .toolbar {
            ToolbarItem {
                Menu {
                    Button("Export as Markdown") { viewModel.exportNotes(format: .markdown) }
                    Button("Export as PDF") { viewModel.exportNotes(format: .pdf) }
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
            }
        }
    }

    private var searchHeader: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.followSecondaryText)
            TextField("Search notes...", text: $viewModel.searchText)
                .textFieldStyle(.plain)
                .font(.custom("Inter", size: 13))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.followBackground)
        .cornerRadius(8)
        .padding(16)
        .background(Color.followSurface)
    }
}

// MARK: - Note Row
struct NoteRow: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(note.content)
                .font(.custom("Inter", size: 13).weight(.medium))
                .foregroundColor(.followInk)
                .lineLimit(2)

            HStack {
                if let highlight = note.highlight {
                    Circle()
                        .fill(highlight.highlightColor.solidColor)
                        .frame(width: 8, height: 8)
                }

                Text(note.formattedDate)
                    .font(.custom("Inter", size: 11))
                    .foregroundColor(.followSecondaryText)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Note Detail View
struct NoteDetailView: View {
    @ObservedObject var note: Note
    @ObservedObject var viewModel: NotesViewModel
    @State private var isEditing = false
    @State private var editedContent = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    if let book = note.book {
                        Text(book.wrappedTitle)
                            .font(.custom("Inter", size: 12).weight(.bold))
                            .foregroundColor(.followAccent)
                            .tracking(1)
                    }

                    HStack {
                        Text(note.formattedDate)
                            .font(.custom("Inter", size: 14))
                            .foregroundColor(.followSecondaryText)

                        Spacer()

                        HStack(spacing: 20) {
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
                                    .foregroundColor(.followAccent) // Keep minimalist
                            }
                            .buttonStyle(.plain)
                        }
                        .foregroundColor(.followSecondaryText)
                    }
                }

                // Highlighted text preview if exists
                if let highlight = note.highlight {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Rectangle()
                                .fill(highlight.highlightColor.solidColor)
                                .frame(width: 4)

                            Text(highlight.selectedText)
                                .font(.custom("Inter", size: 15))
                                .italic()
                                .foregroundColor(.followInk.opacity(0.8))
                                .lineSpacing(4)
                        }
                        .padding(20)
                        .background(Color.followSurface)
                        .cornerRadius(8)
                    }
                }

                // Note Content
                if isEditing {
                    TextEditor(text: $editedContent)
                        .font(.custom("Inter", size: 16))
                        .frame(minHeight: 300)
                        .padding(12)
                        .background(Color.followSurface)
                        .cornerRadius(8)
                        .onChange(of: editedContent) { newValue in
                            viewModel.updateNote(note, content: newValue)
                        }
                } else {
                    Text(note.content)
                        .font(.custom("Inter", size: 16))
                        .lineSpacing(6)
                        .foregroundColor(.followInk)
                        .textSelection(.enabled)
                }

                Spacer()
            }
            .padding(40)
        }
        .background(Color.followBackground)
        .onAppear {
            editedContent = note.content
        }
    }
}
