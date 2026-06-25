import SwiftUI

// MARK: - Book Cell View
struct BookCellView: View {
    @ObservedObject var book: Book
    @EnvironmentObject var appState: AppState

    @State private var isHovered = false
    @State private var showingDeleteAlert = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Cover Image
            coverImage
                .frame(width: 140, height: 190)
                .cornerRadius(8)
                .shadow(color: .black.opacity(0.2), radius: isHovered ? 8 : 4, y: isHovered ? 4 : 2)
                .scaleEffect(isHovered ? 1.02 : 1.0)
                .animation(.easeInOut(duration: 0.2), value: isHovered)

            // Book Info
            VStack(alignment: .leading, spacing: 4) {
                Text(book.wrappedTitle)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(2)
                    .foregroundColor(.primary)

                Text(book.wrappedAuthor)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                // Progress
                if book.readingPercentage > 0 {
                    progressView
                }
            }
            .frame(width: 140, alignment: .leading)
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovered = hovering
            }
        }
        .contextMenu {
            contextMenu
        }
        .alert("Delete Book", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteBook()
            }
        } message: {
            Text("Are you sure you want to delete \"\(book.wrappedTitle)\"?")
        }
    }

    // MARK: - Cover Image
    private var coverImage: some View {
        Group {
            if let coverImage = book.coverImage {
                coverImage
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                defaultCover
            }
        }
    }

    private var defaultCover: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    book.wrappedFormat.color.opacity(0.8),
                    book.wrappedFormat.color.opacity(0.6)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 12) {
                // Format icon
                Image(systemName: book.wrappedFormat.icon)
                    .font(.system(size: 36))
                    .foregroundColor(.white.opacity(0.9))

                // Title
                Text(book.wrappedTitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 12)
            }
        }
    }

    // MARK: - Progress View
    private var progressView: some View {
        VStack(spacing: 4) {
            ProgressView(value: book.readingPercentage)
                .progressViewStyle(.linear)
                .tint(.accentColor)
                .frame(height: 3)

            HStack {
                Text(book.formattedProgress)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)

                Spacer()

                if let lastRead = book.formattedLastRead {
                    Text(lastRead)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    // MARK: - Context Menu
    private var contextMenu: some View {
        Group {
            Button(action: { openBook() }) {
                Label("Open", systemImage: "book")
            }

            if book.readingPercentage > 0 {
                Button(action: { resetProgress() }) {
                    Label("Mark as Unread", systemImage: "arrow.counterclockwise")
                }
            }

            Divider()

            Button(action: { showInFinder() }) {
                Label("Show in Finder", systemImage: "folder")
            }

            Button(action: { shareBook() }) {
                Label("Share", systemImage: "square.and.arrow.up")
            }

            Divider()

            Button(action: { showingDeleteAlert = true }) {
                Label("Delete", systemImage: "trash")
            }
            .foregroundColor(.red)
        }
    }

    // MARK: - Actions
    private func openBook() {
        withAnimation {
            appState.selectedBook = book
            book.updateLastRead()
            PersistenceController.shared.save()
        }
    }

    private func resetProgress() {
        book.progress?.reset()
        PersistenceController.shared.save()
    }

    private func showInFinder() {
        NSWorkspace.shared.selectFile(book.fileURL.path, inFileViewerRootedAtPath: "")
    }

    private func shareBook() {
        let picker = NSSharingServicePicker(items: [book.fileURL])
        if let view = NSApp.keyWindow?.contentView {
            picker.show(relativeTo: .zero, of: view, preferredEdge: .minY)
        }
    }

    private func deleteBook() {
        withAnimation {
            PersistenceController.shared.deleteBook(book)
        }
    }
}

// MARK: - Book Cell Preview
struct BookCellView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let book = Book(context: context)
        book.id = UUID()
        book.title = "Sample Book"
        book.author = "Author Name"
        book.format = "epub"
        book.fileSize = 1024 * 1024
        book.addedAt = Date()

        return BookCellView(book: book)
            .environmentObject(AppState())
            .frame(width: 200, height: 280)
            .padding()
    }
}
