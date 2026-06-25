import SwiftUI
import Combine
import UniformTypeIdentifiers

// MARK: - Library View Model
@MainActor
class LibraryViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var searchText = ""
    @Published var sortType: SortType = .lastRead
    @Published var showingSortOptions = false
    @Published var showingDeleteAlert = false
    @Published var bookToDelete: Book?
    @Published var isImporting = false
    @Published var importProgress: Double = 0
    @Published var importError: String?

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private let importManager = ImportManager.shared

    // MARK: - Initialization
    init() {
        setupSearchDebounce()
        loadSortPreference()
    }

    // MARK: - Setup
    private func setupSearchDebounce() {
        $searchText
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { _ in
                // Search is handled by computed property in view
            }
            .store(in: &cancellables)
    }

    private func loadSortPreference() {
        if let savedSort = UserDefaults.standard.string(forKey: "librarySortType"),
           let type = SortType(rawValue: savedSort) {
            sortType = type
        }
    }

    // MARK: - Sort
    func updateSortType(_ type: SortType) {
        sortType = type
        UserDefaults.standard.set(type.rawValue, forKey: "librarySortType")
    }

    // MARK: - Import
    func importBooks(from urls: [URL]) {
        isImporting = true
        importProgress = 0
        importError = nil

        Task {
            do {
                let total = Double(urls.count)
                for (index, url) in urls.enumerated() {
                    try await importManager.importBook(from: url)
                    importProgress = Double(index + 1) / total
                }
                isImporting = false
            } catch {
                importError = error.localizedDescription
                isImporting = false
            }
        }
    }

    // MARK: - Delete
    func deleteBook(_ book: Book) {
        PersistenceController.shared.deleteBook(book)
        bookToDelete = nil
    }

    // MARK: - Open in Finder
    func showInFinder(_ book: Book) {
        NSWorkspace.shared.selectFile(book.fileURL.path, inFileViewerRootedAtPath: "")
    }
}

// MARK: - Import Manager
class ImportManager: ObservableObject {
    static let shared = ImportManager()

    // MARK: - Supported Types
    private let supportedTypes: [UTType] = [
        UTType(filenameExtension: "epub") ?? .data,
        .pdf,
        .plainText
    ]

    // MARK: - Import Book
    func importBook(from url: URL) async throws {
        // Access security-scoped resource
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        // Validate file
        guard BookParserFactory.validateFile(at: url) else {
            throw ImportError.invalidFile
        }

        // Detect format
        guard let format = BookParserFactory.detectFormat(from: url) else {
            throw ImportError.unsupportedFormat
        }

        // Parse metadata
        let parser = BookParserFactory.parser(for: format)
        let metadata = try await parser.parseMetadata(from: url)

        // Extract cover
        let coverData = try? await parser.extractCover(from: url)

        // Copy file to app's documents directory
        let localURL = try copyFileToLocal(url: url)

        // Get file size
        let attributes = try FileManager.default.attributesOfItem(atPath: localURL.path)
        let fileSize = attributes[.size] as? Int64 ?? 0

        // Create book in Core Data
        let context = PersistenceController.shared.container.viewContext
        context.perform {
            let book = Book.create(
                in: context,
                title: metadata.title,
                author: metadata.author,
                fileURL: localURL,
                format: format,
                fileSize: fileSize,
                coverData: coverData
            )

            do {
                try context.save()
            } catch {
                print("Failed to save book: \(error)")
            }
        }
    }

    // MARK: - Copy File to Local
    private func copyFileToLocal(url: URL) throws -> URL {
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let booksDirectory = documentsDirectory.appendingPathComponent("Books", isDirectory: true)

        // Create directory if needed
        try FileManager.default.createDirectory(at: booksDirectory, withIntermediateDirectories: true)

        let localURL = booksDirectory.appendingPathComponent(url.lastPathComponent)

        // Remove existing file if needed
        if FileManager.default.fileExists(atPath: localURL.path) {
            try FileManager.default.removeItem(at: localURL)
        }

        // Copy file
        try FileManager.default.copyItem(at: url, to: localURL)

        return localURL
    }

    // MARK: - Remove Book File
    func removeBookFile(at url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}

// MARK: - Import Error
enum ImportError: Error, LocalizedError {
    case invalidFile
    case unsupportedFormat
    case fileTooLarge
    case duplicateBook
    case copyFailed

    var errorDescription: String? {
        switch self {
        case .invalidFile:
            return "The file is invalid or corrupted"
        case .unsupportedFormat:
            return "This file format is not supported"
        case .fileTooLarge:
            return "The file exceeds the 100MB limit"
        case .duplicateBook:
            return "This book is already in your library"
        case .copyFailed:
            return "Failed to copy the file"
        }
    }
}

// MARK: - Import Dialog
struct ImportDialog: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = LibraryViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "book.fill")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("Import Books")
                .font(.title2)
                .fontWeight(.medium)

            Text("Select EPUB, PDF, or TXT files to add to your library")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            if viewModel.isImporting {
                ProgressView(value: viewModel.importProgress) {
                    Text("Importing...")
                }
                .progressViewStyle(.linear)
            }

            if let error = viewModel.importError {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
            }

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Button("Choose Files") {
                    openFilePicker()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(30)
        .frame(width: 400)
    }

    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [
            UTType(filenameExtension: "epub") ?? .data,
            .pdf,
            .plainText
        ]

        panel.begin { response in
            if response == .OK {
                viewModel.importBooks(from: panel.urls)
            }
        }
    }
}
