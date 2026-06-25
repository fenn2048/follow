import Foundation
import CoreData
import SwiftUI

// MARK: - Book Entity
@objc(Book)
public class Book: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var title: String
    @NSManaged public var author: String?
    @NSManaged public var coverData: Data?
    @NSManaged public var fileURL: URL
    @NSManaged public var format: String
    @NSManaged public var fileSize: Int64
    @NSManaged public var addedAt: Date
    @NSManaged public var lastReadAt: Date?

    // Relationships
    @NSManaged public var progress: ReadingProgress?
    @NSManaged public var highlights: NSSet?

    // MARK: - Computed Properties
    var wrappedTitle: String {
        title ?? "Untitled"
    }

    var wrappedAuthor: String {
        author ?? "Unknown Author"
    }

    var wrappedFormat: BookFormat {
        BookFormat(rawValue: format) ?? .epub
    }

    var coverImage: Image? {
        guard let data = coverData, let nsImage = NSImage(data: data) else {
            return nil
        }
        return Image(nsImage: nsImage)
    }

    var formattedFileSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSize)
    }

    var formattedLastRead: String? {
        guard let lastRead = lastReadAt else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastRead, relativeTo: Date())
    }

    var highlightsArray: [Highlight] {
        let set = highlights as? Set<Highlight> ?? []
        return Array(set).sorted { $0.createdAt < $1.createdAt }
    }

    // MARK: - Progress
    var readingPercentage: Double {
        progress?.percentage ?? 0.0
    }

    var formattedProgress: String {
        "\(Int(readingPercentage * 100))%"
    }

    // MARK: - Fetch Requests
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Book> {
        return NSFetchRequest<Book>(entityName: "Book")
    }

    @nonobjc public class func fetchByTitle(_ title: String) -> NSFetchRequest<Book> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "title CONTAINS[cd] %@", title)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Book.title, ascending: true)]
        return request
    }

    @nonobjc public class func fetchSorted(by sortType: SortType) -> NSFetchRequest<Book> {
        let request = fetchRequest()
        switch sortType {
        case .lastRead:
            request.sortDescriptors = [
                NSSortDescriptor(keyPath: \Book.lastReadAt, ascending: false),
                NSSortDescriptor(keyPath: \Book.addedAt, ascending: false)
            ]
        case .addedDate:
            request.sortDescriptors = [NSSortDescriptor(keyPath: \Book.addedAt, ascending: false)]
        case .title:
            request.sortDescriptors = [NSSortDescriptor(keyPath: \Book.title, ascending: true)]
        }
        return request
    }
}

// MARK: - Book Format
enum BookFormat: String, CaseIterable, Codable {
    case epub = "epub"
    case pdf = "pdf"
    case txt = "txt"

    var displayName: String {
        switch self {
        case .epub: return "EPUB"
        case .pdf: return "PDF"
        case .txt: return "TXT"
        }
    }

    var icon: String {
        switch self {
        case .epub: return "doc.text"
        case .pdf: return "doc.richtext"
        case .txt: return "doc.plaintext"
        }
    }

    var color: Color {
        switch self {
        case .epub: return .blue
        case .pdf: return .red
        case .txt: return .green
        }
    }
}

// MARK: - Sort Type
enum SortType: String, CaseIterable, Identifiable {
    case lastRead = "lastRead"
    case addedDate = "addedDate"
    case title = "title"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lastRead: return "Last Read"
        case .addedDate: return "Date Added"
        case .title: return "Title"
        }
    }

    var icon: String {
        switch self {
        case .lastRead: return "clock"
        case .addedDate: return "calendar"
        case .title: return "textformat.abc"
        }
    }
}

// MARK: - Book Extension for Core Data
extension Book {
    static func create(
        in context: NSManagedObjectContext,
        title: String,
        author: String?,
        fileURL: URL,
        format: BookFormat,
        fileSize: Int64,
        coverData: Data?
    ) -> Book {
        let book = Book(context: context)
        book.id = UUID()
        book.title = title
        book.author = author
        book.fileURL = fileURL
        book.format = format.rawValue
        book.fileSize = fileSize
        book.coverData = coverData
        book.addedAt = Date()

        // Create associated progress
        let progress = ReadingProgress(context: context)
        progress.id = UUID()
        progress.bookID = book.id
        progress.percentage = 0.0
        progress.updatedAt = Date()
        book.progress = progress

        return book
    }

    func updateLastRead() {
        lastReadAt = Date()
    }

    func addHighlight(_ highlight: Highlight) {
        let mutableHighlights = mutableSetValue(forKey: "highlights")
        mutableHighlights.add(highlight)
    }

    func removeHighlight(_ highlight: Highlight) {
        let mutableHighlights = mutableSetValue(forKey: "highlights")
        mutableHighlights.remove(highlight)
    }
}
