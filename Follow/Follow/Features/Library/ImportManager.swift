import Foundation
import UniformTypeIdentifiers

// MARK: - Import Manager
class ImportManager: ObservableObject {
    static let shared = ImportManager()

    // MARK: - Published Properties
    @Published var isImporting = false
    @Published var importProgress: Double = 0
    @Published var currentImportFile: String?
    @Published var importError: ImportError?

    // MARK: - Private Properties
    private let maxFileSize: Int64 = 100 * 1024 * 1024 // 100MB

    // MARK: - Supported File Types
    static let supportedTypes: [UTType] = [
        UTType(filenameExtension: "epub") ?? .data,
        .pdf,
        .plainText
    ]

    static let supportedExtensions = ["epub", "pdf", "txt", "text"]

    // MARK: - Import Books
    func importBooks(from urls: [URL]) {
        Task { @MainActor in
            isImporting = true
            importProgress = 0
            importError = nil

            let total = Double(urls.count)
            var imported = 0.0

            for url in urls {
                currentImportFile = url.lastPathComponent

                do {
                    try await importBook(from: url)
                    imported += 1
                    importProgress = imported / total
                } catch let error as ImportError {
                    importError = error
                    break
                } catch {
                    importError = .invalidFile
                    break
                }
            }

            isImporting = false
            currentImportFile = nil
        }
    }

    // MARK: - Import Single Book
    func importBook(from url: URL) async throws {
        // Access security-scoped resource
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        // Validate file exists
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ImportError.invalidFile
        }

        // Check file size
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = attributes[.size] as? Int64 ?? 0
        guard fileSize <= maxFileSize else {
            throw ImportError.fileTooLarge
        }

        // Detect format
        guard let format = BookParserFactory.detectFormat(from: url) else {
            throw ImportError.unsupportedFormat
        }

        // Validate file content
        let parser = BookParserFactory.parser(for: format)
        guard parser.validateFile(at: url) else {
            throw ImportError.invalidFile
        }

        // Check for duplicate
        let existingBooks = PersistenceController.shared.fetchBooks()
        let fileName = url.lastPathComponent
        if existingBooks.contains(where: { $0.fileURL.lastPathComponent == fileName }) {
            throw ImportError.duplicateBook
        }

        // Parse metadata
        let metadata = try await parser.parseMetadata(from: url)

        // Extract cover
        let coverData = try? await parser.extractCover(from: url)

        // Copy file to local storage
        let localURL = try copyFileToLocal(url: url, fileName: fileName)

        // Create book record
        await createBookRecord(
            metadata: metadata,
            localURL: localURL,
            fileSize: fileSize,
            coverData: coverData
        )
    }

    // MARK: - Copy File to Local Storage
    private func copyFileToLocal(url: URL, fileName: String) throws -> URL {
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let booksDirectory = documentsDirectory.appendingPathComponent("FollowReader/Books", isDirectory: true)

        // Create directory if needed
        try FileManager.default.createDirectory(at: booksDirectory, withIntermediateDirectories: true)

        let localURL = booksDirectory.appendingPathComponent(fileName)

        // Handle duplicate filenames
        var finalURL = localURL
        var counter = 1
        while FileManager.default.fileExists(atPath: finalURL.path) {
            let nameWithoutExtension = (fileName as NSString).deletingPathExtension
            let pathExtension = (fileName as NSString).pathExtension
            let newFileName = "\(nameWithoutExtension)_\(counter).\(pathExtension)"
            finalURL = booksDirectory.appendingPathComponent(newFileName)
            counter += 1
        }

        // Copy file
        do {
            try FileManager.default.copyItem(at: url, to: finalURL)
            return finalURL
        } catch {
            throw ImportError.copyFailed
        }
    }

    // MARK: - Create Book Record
    @MainActor
    private func createBookRecord(
        metadata: BookMetadata,
        localURL: URL,
        fileSize: Int64,
        coverData: Data?
    ) {
        let context = PersistenceController.shared.container.viewContext

        let book = Book.create(
            in: context,
            title: metadata.title,
            author: metadata.author,
            fileURL: localURL,
            format: metadata.format,
            fileSize: fileSize,
            coverData: coverData
        )

        PersistenceController.shared.save()
    }

    // MARK: - Remove Book
    func removeBook(_ book: Book) {
        // Remove file
        if FileManager.default.fileExists(atPath: book.fileURL.path) {
            try? FileManager.default.removeItem(at: book.fileURL)
        }

        // Remove from Core Data
        let context = PersistenceController.shared.container.viewContext
        context.delete(book)
        PersistenceController.shared.save()
    }

    // MARK: - Calculate Total Size
    func calculateTotalSize() -> String {
        let books = PersistenceController.shared.fetchBooks()
        let totalSize = books.reduce(0) { $0 + $1.fileSize }

        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: totalSize)
    }

    // MARK: - Clear All Books
    func clearAllBooks() {
        let books = PersistenceController.shared.fetchBooks()
        for book in books {
            removeBook(book)
        }
    }
}

// MARK: - Import Error
enum ImportError: Error, LocalizedError, Identifiable {
    case invalidFile
    case unsupportedFormat
    case fileTooLarge
    case duplicateBook
    case copyFailed
    case parsingFailed(String)

    var id: String {
        switch self {
        case .invalidFile: return "invalidFile"
        case .unsupportedFormat: return "unsupportedFormat"
        case .fileTooLarge: return "fileTooLarge"
        case .duplicateBook: return "duplicateBook"
        case .copyFailed: return "copyFailed"
        case .parsingFailed: return "parsingFailed"
        }
    }

    var errorDescription: String? {
        switch self {
        case .invalidFile:
            return "The file is invalid or corrupted"
        case .unsupportedFormat:
            return "This file format is not supported. Please use EPUB, PDF, or TXT files"
        case .fileTooLarge:
            return "The file exceeds the 100MB limit"
        case .duplicateBook:
            return "This book is already in your library"
        case .copyFailed:
            return "Failed to copy the file to the library"
        case .parsingFailed(let message):
            return "Failed to parse the file: \(message)"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .invalidFile:
            return "Try opening the file in another app to verify it's not corrupted"
        case .unsupportedFormat:
            return "Convert the file to EPUB, PDF, or TXT format"
        case .fileTooLarge:
            return "Try splitting the file into smaller parts"
        case .duplicateBook:
            return "The book is already in your library"
        case .copyFailed:
            return "Check that you have enough disk space"
        case .parsingFailed:
            return "The file may be corrupted or in an unsupported format"
        }
    }
}
