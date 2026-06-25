import CoreData
import CloudKit
import SwiftUI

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

    // MARK: - Remote Change Handling
    @objc private func storeRemoteChange(_ notification: Notification) {
        // Handle remote changes from CloudKit
        CloudKitSyncManager.shared.handleRemoteChange(notification)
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

    func fetchNotes(searchText: String? = nil) -> [Note] {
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

    func fetchNotes(for bookID: UUID) -> [Note] {
        let request = Note.fetchByBookID(bookID)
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
    func exportNotes(format: ExportFormat) -> Data? {
        let notes = fetchNotes()

        switch format {
        case .markdown:
            return exportToMarkdown(notes)
        case .pdf:
            return nil // Simple placeholder
        }
    }

    private func exportToMarkdown(_ notes: [Note]) -> Data? {
        var markdown = "# Notes Export\n\n"
        markdown += "Exported on \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))\n\n"

        let groupedNotes = Dictionary(grouping: notes) { $0.bookID }
        for (_, bookNotes) in groupedNotes {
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
}
