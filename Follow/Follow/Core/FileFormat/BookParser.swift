import Foundation

// MARK: - Book Parser Protocol
protocol BookParser {
    /// Parse the book file and extract metadata
    func parseMetadata(from url: URL) async throws -> BookMetadata

    /// Extract cover image data
    func extractCover(from url: URL) async throws -> Data?

    /// Extract table of contents
    func extractTableOfContents(from url: URL) async throws -> [TableOfContentsItem]

    /// Get total pages/progress units
    func getTotalProgressUnits(from url: URL) async throws -> Int

    /// Extract text content for search
    func extractTextContent(from url: URL) async throws -> String

    /// Validate the file format
    func validateFile(at url: URL) -> Bool
}

// MARK: - Book Metadata
struct BookMetadata {
    let title: String
    let author: String?
    let format: BookFormat
    let fileSize: Int64
    let pageCount: Int?
    let chapterCount: Int?
    let language: String?
    let publisher: String?
    let publicationDate: Date?
    let description: String?
    let isbn: String?

    init(
        title: String,
        author: String? = nil,
        format: BookFormat,
        fileSize: Int64,
        pageCount: Int? = nil,
        chapterCount: Int? = nil,
        language: String? = nil,
        publisher: String? = nil,
        publicationDate: Date? = nil,
        description: String? = nil,
        isbn: String? = nil
    ) {
        self.title = title
        self.author = author
        self.format = format
        self.fileSize = fileSize
        self.pageCount = pageCount
        self.chapterCount = chapterCount
        self.language = language
        self.publisher = publisher
        self.publicationDate = publicationDate
        self.description = description
        self.isbn = isbn
    }
}

// MARK: - Table of Contents Item
struct TableOfContentsItem: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let level: Int
    let pageNumber: Int?
    let chapterIndex: Int
    let href: String?

    init(
        title: String,
        level: Int = 0,
        pageNumber: Int? = nil,
        chapterIndex: Int = 0,
        href: String? = nil
    ) {
        self.title = title
        self.level = level
        self.pageNumber = pageNumber
        self.chapterIndex = chapterIndex
        self.href = href
    }

    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: TableOfContentsItem, rhs: TableOfContentsItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Book Content
struct BookContent {
    let chapters: [Chapter]
    let totalPages: Int
    let totalCharacters: Int

    init(chapters: [Chapter], totalPages: Int, totalCharacters: Int) {
        self.chapters = chapters
        self.totalPages = totalPages
        self.totalCharacters = totalCharacters
    }
}

struct Chapter {
    let index: Int
    let title: String?
    let content: String
    let startPage: Int?
    let startCharacter: Int

    init(index: Int, title: String? = nil, content: String, startPage: Int? = nil, startCharacter: Int = 0) {
        self.index = index
        self.title = title
        self.content = content
        self.startPage = startPage
        self.startCharacter = startCharacter
    }
}

// MARK: - Search Result
struct SearchResult: Identifiable {
    let id = UUID()
    let pageNumber: Int?
    let chapterIndex: Int?
    let context: String
    let matchRange: Range<String.Index>
    let previewText: String

    init(pageNumber: Int? = nil, chapterIndex: Int? = nil, context: String, matchRange: Range<String.Index>, previewText: String? = nil) {
        self.pageNumber = pageNumber
        self.chapterIndex = chapterIndex
        self.context = context
        self.matchRange = matchRange
        self.previewText = previewText ?? Self.createPreview(from: context, matchRange: matchRange)
    }

    private static func createPreview(from context: String, matchRange: Range<String.Index>) -> String {
        let maxLength = 100
        let start = context.index(matchRange.lowerBound, offsetBy: -min(30, context.distance(from: context.startIndex, to: matchRange.lowerBound)), limitedBy: context.startIndex) ?? context.startIndex
        let end = context.index(matchRange.upperBound, offsetBy: min(30, context.distance(from: matchRange.upperBound, to: context.endIndex)), limitedBy: context.endIndex) ?? context.endIndex

        var preview = ""
        if start != context.startIndex {
            preview += "..."
        }
        preview += String(context[start..<end])
        if end != context.endIndex {
            preview += "..."
        }
        return preview
    }
}

// MARK: - Parser Error
enum BookParserError: Error, LocalizedError {
    case fileNotFound
    case invalidFormat
    case parsingFailed(String)
    case unsupportedFeature
    case corruptedFile
    case encryptionNotSupported

    var errorDescription: String? {
        switch self {
        case .fileNotFound:
            return "File not found"
        case .invalidFormat:
            return "Invalid file format"
        case .parsingFailed(let message):
            return "Parsing failed: \(message)"
        case .unsupportedFeature:
            return "Unsupported feature"
        case .corruptedFile:
            return "File is corrupted"
        case .encryptionNotSupported:
            return "Encrypted files are not supported"
        }
    }
}

// MARK: - Parser Factory
class BookParserFactory {
    static func parser(for format: BookFormat) -> BookParser {
        switch format {
        case .epub:
            return EPUBParser()
        case .pdf:
            return PDFParser()
        case .txt:
            return TXTParser()
        }
    }

    static func detectFormat(from url: URL) -> BookFormat? {
        let pathExtension = url.pathExtension.lowercased()

        switch pathExtension {
        case "epub":
            return .epub
        case "pdf":
            return .pdf
        case "txt", "text":
            return .txt
        default:
            return nil
        }
    }

    static func validateFile(at url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return false
        }

        guard let format = detectFormat(from: url) else {
            return false
        }

        let parser = parser(for: format)
        return parser.validateFile(at: url)
    }
}
