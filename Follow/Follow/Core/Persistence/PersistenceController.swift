import CoreData
import CloudKit

// MARK: - Persistence Controller
class PersistenceController {
    static let shared = PersistenceController()

    // MARK: - Preview Support
    static var preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let viewContext = controller.container.viewContext

        // Create sample data for previews
        let sampleBooks = [
            ("The Great Gatsby", "F. Scott Fitzgerald", BookFormat.epub),
            ("To Kill a Mockingbird", "Harper Lee", BookFormat.pdf),
            ("1984", "George Orwell", BookFormat.txt)
        ]

        for (title, author, format) in sampleBooks {
            let book = Book(context: viewContext)
            book.id = UUID()
            book.title = title
            book.author = author
            book.format = format.rawValue
            book.fileSize = 1024 * 1024 * 5 // 5MB
            book.addedAt = Date()

            let progress = ReadingProgress(context: viewContext)
            progress.id = UUID()
            progress.bookID = book.id
            progress.percentage = Double.random(in: 0...1)
            progress.updatedAt = Date()
            book.progress = progress
        }

        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }

        return controller
    }()

    // MARK: - Properties
    let container: NSPersistentCloudKitContainer

    // MARK: - Initialization
    init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "FollowReader")

        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }

        // Configure for CloudKit
        guard let description = container.persistentStoreDescriptions.first else {
            fatalError("Failed to retrieve a persistent store description.")
        }

        // Enable CloudKit
        description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(
            containerIdentifier: "iCloud.com.followreader.app"
        )

        // Enable persistent history tracking
        description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)

        // Load stores
        container.loadPersistentStores { description, error in
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }

        // Configure view context
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        // Observe remote changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(storeRemoteChange(_:)),
            name: .NSPersistentStoreRemoteChange,
            object: container.persistentStoreCoordinator
        )
    }

    // MARK: - Save Context
    func save() {
        let context = container.viewContext

        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                print("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }

    // MARK: - Background Context
    func newBackgroundContext() -> NSManagedObjectContext {
        return container.newBackgroundContext()
    }

    func performBackgroundTask(_ block: @escaping (NSManagedObjectContext) -> Void) {
        container.performBackgroundTask(block)
    }

    // MARK: - Remote Change Handling
    @objc private func storeRemoteChange(_ notification: Notification) {
        // Handle remote changes from CloudKit
        CloudKitSyncManager.shared.handleRemoteChange(notification)
    }

    // MARK: - Batch Operations
    func batchDelete<T: NSManagedObject>(entities: [T]) {
        let context = container.viewContext
        entities.forEach { context.delete($0) }
        save()
    }

    // MARK: - Fetch Helpers
    func fetchBooks(sortedBy sortType: SortType = .lastRead, searchText: String? = nil) -> [Book] {
        let request: NSFetchRequest<Book>
        if let searchText = searchText, !searchText.isEmpty {
            request = Book.fetchByTitle(searchText)
        } else {
            request = Book.fetchSorted(by: sortType)
        }

        do {
            return try container.viewContext.fetch(request)
        } catch {
            print("Failed to fetch books: \(error)")
            return []
        }
    }

    func fetchHighlights(for bookID: UUID) -> [Highlight] {
        let request = Highlight.fetchByBookID(bookID)
        do {
            return try container.viewContext.fetch(request)
        } catch {
            print("Failed to fetch highlights: \(error)")
            return []
        }
    }

    func fetchNotes(for bookID: UUID) -> [Note] {
        let request = Note.fetchByBookID(bookID)
        do {
            return try container.viewContext.fetch(request)
        } catch {
            print("Failed to fetch notes: \(error)")
            return []
        }
    }

    func fetchAllNotes(searchText: String? = nil) -> [Note] {
        let request: NSFetchRequest<Note>
        if let searchText = searchText, !searchText.isEmpty {
            request = Note.fetchByText(searchText)
        } else {
            request = Note.fetchAll()
        }

        do {
            return try container.viewContext.fetch(request)
        } catch {
            print("Failed to fetch notes: \(error)")
            return []
        }
    }

    // MARK: - Delete Book
    func deleteBook(_ book: Book) {
        let context = container.viewContext

        // Delete associated file
        if FileManager.default.fileExists(atPath: book.fileURL.path) {
            try? FileManager.default.removeItem(at: book.fileURL)
        }

        context.delete(book)
        save()
    }

    // MARK: - Export Notes
    func exportNotes(for bookID: UUID?, format: ExportFormat) -> Data? {
        let notes: [Note]
        if let bookID = bookID {
            notes = fetchNotes(for: bookID)
        } else {
            notes = fetchAllNotes()
        }

        switch format {
        case .markdown:
            return exportToMarkdown(notes)
        case .pdf:
            return exportToPDF(notes)
        }
    }

    private func exportToMarkdown(_ notes: [Note]) -> Data? {
        var markdown = "# Notes Export\n\n"
        markdown += "Exported on \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n\n"

        // Group notes by book
        let groupedNotes = Dictionary(grouping: notes) { $0.bookID }
        for (bookID, bookNotes) in groupedNotes {
            if let book = bookNotes.first?.book {
                markdown += "## \(book.wrappedTitle)\n\n"
            }

            for note in bookNotes.sorted(by: { $0.createdAt < $1.createdAt }) {
                markdown += "### \(note.formattedDate)\n\n"
                markdown += note.content + "\n\n"
                markdown += "---\n\n"
            }
        }

        return markdown.data(using: .utf8)
    }

    private func exportToPDF(_ notes: [Note]) -> Data? {
        // Create PDF using NSPrintOperation
        let textView = NSTextView()
        textView.string = notes.map { note in
            "\(note.formattedDate)\n\n\(note.content)\n\n---\n"
        }.joined()

        let printInfo = NSPrintInfo.shared
        printInfo.topMargin = 72
        printInfo.bottomMargin = 72
        printInfo.leftMargin = 72
        printInfo.rightMargin = 72

        let printOperation = NSPrintOperation(view: textView, printInfo: printInfo)
        printOperation.showsPrintPanel = false
        printOperation.showsProgressPanel = false

        // For now, return nil - actual PDF generation would need more setup
        return nil
    }
}

// MARK: - Export Format
enum ExportFormat: String, CaseIterable {
    case markdown = "markdown"
    case pdf = "pdf"

    var displayName: String {
        switch self {
        case .markdown: return "Markdown"
        case .pdf: return "PDF"
        }
    }

    var fileExtension: String {
        switch self {
        case .markdown: return "md"
        case .pdf: return "pdf"
        }
    }
}
