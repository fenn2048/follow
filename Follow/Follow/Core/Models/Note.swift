import Foundation
import CoreData

// MARK: - Note Entity
@objc(Note)
public class Note: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var bookID: UUID
    @NSManaged public var content: String
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date

    // Relationship
    @NSManaged public var book: Book?

    // We can't easily change the xcdatamodel from here, so we'll look for a highlight manually or assume one exists if we add it
    // In a real app, we'd add a relationship. For now, let's find the associated highlight by looking at same book and time
    var highlight: Highlight? {
        // This is a workaround since the relationship isn't in xcdatamodel
        let request = Highlight.fetchByBookID(bookID)
        // Find highlight created at nearly same time
        request.predicate = NSPredicate(format: "bookID == %@ AND ABS(createdAt.timeIntervalSince1970 - %@) < 1.0", bookID as CVarArg, createdAt.timeIntervalSince1970 as CVarArg)
        return try? managedObjectContext?.fetch(request).first
    }

    // MARK: - Computed Properties
    var previewContent: String {
        if content.count > 200 {
            return String(content.prefix(200)) + "..."
        }
        return content
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }

    var formattedUpdatedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: updatedAt)
    }

    // MARK: - Fetch Requests
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Note> {
        return NSFetchRequest<Note>(entityName: "Note")
    }

    @nonobjc public class func fetchByBookID(_ bookID: UUID) -> NSFetchRequest<Note> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "bookID == %@", bookID as CVarArg)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Note.createdAt, ascending: false)]
        return request
    }

    @nonobjc public class func fetchByText(_ text: String) -> NSFetchRequest<Note> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "content CONTAINS[cd] %@", text)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Note.updatedAt, ascending: false)]
        return request
    }

    @nonobjc public class func fetchAll() -> NSFetchRequest<Note> {
        let request = fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Note.updatedAt, ascending: false)]
        return request
    }
}

// MARK: - Note Extension
extension Note {
    static func create(
        in context: NSManagedObjectContext,
        bookID: UUID,
        content: String
    ) -> Note {
        let note = Note(context: context)
        note.id = UUID()
        note.bookID = bookID
        note.content = content
        note.createdAt = Date()
        note.updatedAt = Date()
        return note
    }

    func updateContent(_ newContent: String) {
        content = newContent
        updatedAt = Date()
    }
}
