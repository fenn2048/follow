import Foundation
import CoreData
import SwiftUI

// MARK: - Highlight Entity
@objc(Highlight)
public class Highlight: NSManagedObject, Identifiable {
    @NSManaged public var id: UUID
    @NSManaged public var bookID: UUID
    @NSManaged public var selectedText: String
    @NSManaged public var note: String?
    @NSManaged public var colorIndex: Int16
    @NSManaged public var rangeStart: Int64
    @NSManaged public var rangeEnd: Int64
    @NSManaged public var createdAt: Date
    @NSManaged public var updatedAt: Date

    // Relationship
    @NSManaged public var book: Book?

    // MARK: - Computed Properties
    var wrappedNote: String? {
        note?.isEmpty == false ? note : nil
    }

    var highlightColor: HighlightColor {
        HighlightColor(rawValue: Int(colorIndex)) ?? .yellow
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }

    var previewText: String {
        if selectedText.count > 100 {
            return String(selectedText.prefix(100)) + "..."
        }
        return selectedText
    }

    // MARK: - Fetch Requests
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Highlight> {
        return NSFetchRequest<Highlight>(entityName: "Highlight")
    }

    @nonobjc public class func fetchByBookID(_ bookID: UUID) -> NSFetchRequest<Highlight> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "bookID == %@", bookID as CVarArg)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Highlight.rangeStart, ascending: true)]
        return request
    }

    @nonobjc public class func fetchByText(_ text: String) -> NSFetchRequest<Highlight> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "selectedText CONTAINS[cd] %@ OR note CONTAINS[cd] %@", text, text)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Highlight.createdAt, ascending: false)]
        return request
    }
}

// MARK: - Highlight Extension
extension Highlight {
    static func create(
        in context: NSManagedObjectContext,
        bookID: UUID,
        selectedText: String,
        note: String?,
        colorIndex: Int,
        rangeStart: Int,
        rangeEnd: Int
    ) -> Highlight {
        let highlight = Highlight(context: context)
        highlight.id = UUID()
        highlight.bookID = bookID
        highlight.selectedText = selectedText
        highlight.note = note
        highlight.colorIndex = Int16(colorIndex)
        highlight.rangeStart = Int64(rangeStart)
        highlight.rangeEnd = Int64(rangeEnd)
        highlight.createdAt = Date()
        highlight.updatedAt = Date()
        return highlight
    }

    func updateNote(_ newNote: String?) {
        note = newNote
        updatedAt = Date()
    }

    func updateColor(_ newColor: HighlightColor) {
        colorIndex = Int16(newColor.rawValue)
        updatedAt = Date()
    }
}

// MARK: - Highlight Color
enum HighlightColor: Int, CaseIterable, Identifiable {
    case yellow = 0
    case green = 1
    case blue = 2
    case pink = 3
    case purple = 4

    var id: Int { rawValue }

    var color: Color {
        switch self {
        case .yellow: return Color(hex: "FFEB3B").opacity(0.4)
        case .green: return Color(hex: "4CAF50").opacity(0.4)
        case .blue: return Color(hex: "2196F3").opacity(0.4)
        case .pink: return Color(hex: "E91E63").opacity(0.4)
        case .purple: return Color(hex: "9C27B0").opacity(0.4)
        }
    }

    var solidColor: Color {
        switch self {
        case .yellow: return Color(hex: "FFEB3B")
        case .green: return Color(hex: "4CAF50")
        case .blue: return Color(hex: "2196F3")
        case .pink: return Color(hex: "E91E63")
        case .purple: return Color(hex: "9C27B0")
        }
    }

    var displayName: String {
        switch self {
        case .yellow: return "Yellow"
        case .green: return "Green"
        case .blue: return "Blue"
        case .pink: return "Pink"
        case .purple: return "Purple"
        }
    }

    var icon: String {
        switch self {
        case .yellow: return "circle.fill"
        case .green: return "circle.fill"
        case .blue: return "circle.fill"
        case .pink: return "circle.fill"
        case .purple: return "circle.fill"
        }
    }
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Highlight Snapshot (for sync)
struct HighlightSnapshot: Codable, Identifiable {
    let id: UUID
    let bookID: UUID
    let selectedText: String
    let note: String?
    let colorIndex: Int
    let rangeStart: Int
    let rangeEnd: Int
    let createdAt: Date
    let updatedAt: Date

    init(from highlight: Highlight) {
        self.id = highlight.id
        self.bookID = highlight.bookID
        self.selectedText = highlight.selectedText
        self.note = highlight.note
        self.colorIndex = Int(highlight.colorIndex)
        self.rangeStart = Int(highlight.rangeStart)
        self.rangeEnd = Int(highlight.rangeEnd)
        self.createdAt = highlight.createdAt
        self.updatedAt = highlight.updatedAt
    }

    func apply(to highlight: Highlight) {
        highlight.selectedText = selectedText
        highlight.note = note
        highlight.colorIndex = Int16(colorIndex)
        highlight.rangeStart = Int64(rangeStart)
        highlight.rangeEnd = Int64(rangeEnd)
        highlight.updatedAt = updatedAt
    }
}
