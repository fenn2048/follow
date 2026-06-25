import Foundation
import CoreData

// MARK: - Reading Progress Entity
@objc(ReadingProgress)
public class ReadingProgress: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var bookID: UUID
    @NSManaged public var chapterIndex: Int32
    @NSManaged public var pageNumber: Int32
    @NSManaged public var characterOffset: Int64
    @NSManaged public var percentage: Double
    @NSManaged public var updatedAt: Date?

    // Relationship
    @NSManaged public var book: Book?

    // MARK: - Fetch Requests
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ReadingProgress> {
        return NSFetchRequest<ReadingProgress>(entityName: "ReadingProgress")
    }

    @nonobjc public class func fetchByBookID(_ bookID: UUID) -> NSFetchRequest<ReadingProgress> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "bookID == %@", bookID as CVarArg)
        return request
    }
}

// MARK: - Reading Progress Extension
extension ReadingProgress {
    /// Update progress for EPUB format
    func updateEPUBProgress(chapterIndex: Int, percentage: Double) {
        self.chapterIndex = Int32(chapterIndex)
        self.percentage = min(max(percentage, 0.0), 1.0)
        self.updatedAt = Date()
    }

    /// Update progress for PDF format
    func updatePDFProgress(pageNumber: Int, totalPages: Int) {
        self.pageNumber = Int32(pageNumber)
        self.percentage = totalPages > 0 ? Double(pageNumber) / Double(totalPages) : 0.0
        self.updatedAt = Date()
    }

    /// Update progress for TXT format
    func updateTXTProgress(characterOffset: Int, totalCharacters: Int) {
        self.characterOffset = Int64(characterOffset)
        self.percentage = totalCharacters > 0 ? Double(characterOffset) / Double(totalCharacters) : 0.0
        self.updatedAt = Date()
    }

    /// Get progress description based on format
    func progressDescription(for format: BookFormat) -> String {
        switch format {
        case .epub:
            return "Chapter \(chapterIndex + 1)"
        case .pdf:
            return "Page \(pageNumber + 1)"
        case .txt:
            return "\(Int(percentage * 100))%"
        }
    }

    /// Reset progress
    func reset() {
        chapterIndex = 0
        pageNumber = 0
        characterOffset = 0
        percentage = 0.0
        updatedAt = Date()
    }
}

// MARK: - Progress Snapshot (for sync)
struct ProgressSnapshot: Codable, Identifiable {
    let id: UUID
    let bookID: UUID
    let chapterIndex: Int
    let pageNumber: Int
    let characterOffset: Int
    let percentage: Double
    let updatedAt: Date

    init(from progress: ReadingProgress) {
        self.id = progress.id
        self.bookID = progress.bookID
        self.chapterIndex = Int(progress.chapterIndex)
        self.pageNumber = Int(progress.pageNumber)
        self.characterOffset = Int(progress.characterOffset)
        self.percentage = progress.percentage
        self.updatedAt = progress.updatedAt ?? Date()
    }

    func apply(to progress: ReadingProgress) {
        progress.chapterIndex = Int32(chapterIndex)
        progress.pageNumber = Int32(pageNumber)
        progress.characterOffset = Int64(characterOffset)
        progress.percentage = percentage
        progress.updatedAt = updatedAt
    }
}
