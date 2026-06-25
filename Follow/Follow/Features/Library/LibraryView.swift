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
                EmptyStateView.emptyLibrary {
                    appState.showImportDialog = true
                }
            } else {
                bookGrid
            }
        }
        .background(Color.followBackground)
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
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
        HStack(spacing: 16) {
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.followSecondaryText)
                TextField("Search library...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.custom("Inter", size: 14))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.followSurface)
            .cornerRadius(8)
            .frame(maxWidth: 300)

            Spacer()

            // Sort Button
            Menu {
                ForEach(SortType.allCases) { type in
                    Button(action: { viewModel.updateSortType(type) }) {
                        HStack {
                            Text(type.displayName)
                            if viewModel.sortType == type {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                    Text("Sort")
                }
                .font(.custom("Inter", size: 13).weight(.medium))
                .foregroundColor(.followInk)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.followSurface)
                .cornerRadius(8)
            }
            .menuStyle(.borderlessButton)

            // Add Book Button
            Button(action: { appState.showImportDialog = true }) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.followAccent)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .background(Color.followBackground)
    }

    // MARK: - Book Grid
    private var bookGrid: some View {
        ScrollView {
            LazyVGrid(
                columns: [
                    GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 24)
                ],
                spacing: 32
            ) {
                ForEach(filteredBooks) { book in
                    BookCellView(book: book)
                        .onTapGesture {
                            openBook(book)
                        }
                        .contextMenu {
                            bookContextMenu(for: book)
                        }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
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
