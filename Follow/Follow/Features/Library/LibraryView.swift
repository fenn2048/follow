import SwiftUI
import CoreData

// MARK: - Library View
struct LibraryView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel = LibraryViewModel()

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Book.lastReadAt, ascending: false)],
        animation: .default
    )
    private var books: FetchedResults<Book>

    var body: some View {
        VStack(spacing: 0) {
            // Header
            libraryHeader

            // Content
            if books.isEmpty {
                emptyState
            } else {
                bookGrid
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
        }
        .sheet(isPresented: $viewModel.showingSortOptions) {
            SortOptionsSheet(sortType: $viewModel.sortType)
        }
        .alert("Delete Book", isPresented: $viewModel.showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                if let book = viewModel.bookToDelete {
                    deleteBook(book)
                }
            }
        } message: {
            Text("Are you sure you want to delete this book? This action cannot be undone.")
        }
    }

    // MARK: - Header
    private var libraryHeader: some View {
        HStack {
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search books...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)

            Spacer()

            // Sort Button
            Button(action: { viewModel.showingSortOptions = true }) {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.sortType.icon)
                    Text(viewModel.sortType.displayName)
                }
            }
            .buttonStyle(.plain)
            .padding(8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)

            // Add Book Button
            Button(action: { appState.showImportDialog = true }) {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
            .padding(8)
            .background(Color.accentColor)
            .foregroundColor(.white)
            .cornerRadius(8)
        }
        .padding()
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "books.vertical")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("Your Library is Empty")
                .font(.title2)
                .fontWeight(.medium)

            Text("Drag and drop EPUB, PDF, or TXT files here to add books")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Import Books") {
                appState.showImportDialog = true
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Book Grid
    private var bookGrid: some View {
        ScrollView {
            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 20)
                ],
                spacing: 20
            ) {
                ForEach(filteredBooks) { book in
                    BookCellView(book: book)
                        .contextMenu {
                            bookContextMenu(for: book)
                        }
                        .onTapGesture {
                            openBook(book)
                        }
                }
            }
            .padding()
        }
    }

    // MARK: - Filtered Books
    private var filteredBooks: [Book] {
        var result = Array(books)

        // Apply search filter
        if !viewModel.searchText.isEmpty {
            result = result.filter { book in
                book.wrappedTitle.localizedCaseInsensitiveContains(viewModel.searchText) ||
                book.wrappedAuthor.localizedCaseInsensitiveContains(viewModel.searchText)
            }
        }

        // Apply sort
        switch viewModel.sortType {
        case .lastRead:
            result.sort { ($0.lastReadAt ?? .distantPast) > ($1.lastReadAt ?? .distantPast) }
        case .addedDate:
            result.sort { $0.addedAt > $1.addedAt }
        case .title:
            result.sort { $0.wrappedTitle < $1.wrappedTitle }
        }

        return result
    }

    // MARK: - Context Menu
    private func bookContextMenu(for book: Book) -> some View {
        Group {
            Button("Open") {
                openBook(book)
            }

            Button("Mark as Unread") {
                book.progress?.reset()
                viewContext.saveContextOrLog()
            }

            Divider()

            Button("Show in Finder") {
                NSWorkspace.shared.selectFile(book.fileURL.path, inFileViewerRootedAtPath: "")
            }

            Divider()

            Button("Delete", role: .destructive) {
                viewModel.bookToDelete = book
                viewModel.showingDeleteAlert = true
            }
        }
    }

    // MARK: - Actions
    private func openBook(_ book: Book) {
        withAnimation {
            appState.selectedBook = book
            book.updateLastRead()
            viewContext.saveContextOrLog()
        }
    }

    private func deleteBook(_ book: Book) {
        withAnimation {
            PersistenceController.shared.deleteBook(book)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        var urls: [URL] = []
        let group = DispatchGroup()

        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier("public.file-url") {
                group.enter()
                provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { item, error in
                    defer { group.leave() }
                    if let data = item as? Data,
                       let url = URL(dataRepresentation: data, relativeTo: nil) {
                        urls.append(url)
                    }
                }
            }
        }

        group.notify(queue: .main) {
            if !urls.isEmpty {
                viewModel.importBooks(from: urls)
            }
        }

        return true
    }
}

// MARK: - Sort Options Sheet
struct SortOptionsSheet: View {
    @Binding var sortType: SortType
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Sort Books By")
                .font(.headline)

            VStack(spacing: 12) {
                ForEach(SortType.allCases) { type in
                    Button(action: {
                        sortType = type
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: type.icon)
                                .frame(width: 24)
                            Text(type.displayName)
                            Spacer()
                            if sortType == type {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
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
        .frame(width: 300)
    }
}

// MARK: - View Context Extension
extension NSManagedObjectContext {
    func saveContextOrLog() {
        do {
            try save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
}
