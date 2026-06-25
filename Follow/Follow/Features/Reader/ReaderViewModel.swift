import SwiftUI
import Combine
import PDFKit

// MARK: - Reader View Model
@MainActor
class ReaderViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var isLoading = false
    @Published var currentPage = 0
    @Published var totalPages = 1
    @Published var currentChapter: String?
    @Published var toc: [TOCItem] = []
    @Published var txtPages: [String] = []
    @Published var pdfDocument: PDFDocument?

    // Reader Settings
    @Published var fontSize: Double = 16
    @Published var fontFamily: String = "Inter"
    @Published var lineSpacing: Double = 1.5
    @Published var paragraphSpacing: Double = 16
    @Published var readerBackgroundColor: Color = .followBackground
    @Published var readerTextColor: Color = .followInk
    @Published var isSinglePage: Bool = true

    // MARK: - Private Properties
    private let book: Book
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults = UserDefaults.standard

    // MARK: - Initialization
    init(book: Book) {
        self.book = book
        loadSettings()
        loadBookContent()
    }

    // MARK: - Load Content
    private func loadBookContent() {
        isLoading = true

        Task {
            switch book.wrappedFormat {
            case .txt:
                loadTXTContent()
            case .pdf:
                loadPDFContent()
            case .epub:
                loadEPUBContent()
            }

            isLoading = false
            loadLastReadingPosition()
        }
    }

    private func loadTXTContent() {
        do {
            let content = try String(contentsOf: book.fileURL, encoding: .utf8)
            let charsPerPage = 1500
            var pages: [String] = []
            var currentIndex = content.startIndex

            while currentIndex < content.endIndex {
                let nextIndex = content.index(currentIndex, offsetBy: charsPerPage, limitedBy: content.endIndex) ?? content.endIndex
                pages.append(String(content[currentIndex..<nextIndex]))
                currentIndex = nextIndex
            }

            txtPages = pages
            totalPages = pages.count
        } catch {
            print("Failed to load TXT: \(error)")
        }
    }

    private func loadPDFContent() {
        if let document = PDFDocument(url: book.fileURL) {
            self.pdfDocument = document
            self.totalPages = document.pageCount

            // Mock TOC from PDF Outlines in real app
            toc = []
        }
    }

    private func loadEPUBContent() {
        // Mocking EPUB content for now as it usually requires a streamer
        toc = [
            TOCItem(id: "1", title: "Chapter 1: The Beginning", pageNumber: 0),
            TOCItem(id: "2", title: "Chapter 2: The Middle", pageNumber: 10),
            TOCItem(id: "3", title: "Chapter 3: The End", pageNumber: 25)
        ]
        totalPages = 50
    }

    // MARK: - Navigation
    func nextPage() {
        let step = isSinglePage ? 1 : 2
        if currentPage + step < totalPages {
            currentPage += step
        } else if currentPage + 1 < totalPages {
            currentPage += 1
        }
    }

    func previousPage() {
        let step = isSinglePage ? 1 : 2
        if currentPage - step >= 0 {
            currentPage -= step
        } else if currentPage - 1 >= 0 {
            currentPage -= 1
        }
    }

    func goToPage(_ page: Int) {
        if page >= 0 && page < totalPages {
            currentPage = page
        }
    }

    func goToChapter(_ item: TOCItem) {
        if let page = item.pageNumber {
            goToPage(page)
            currentChapter = item.id
        }
    }

    // MARK: - Progress
    var progressPercentage: Double {
        guard totalPages > 1 else { return 1.0 }
        return Double(currentPage) / Double(totalPages - 1)
    }

    func saveReadingProgress() {
        if let progress = book.progress {
            progress.percentage = progressPercentage
            progress.updatedAt = Date()
            PersistenceController.shared.save()
        }
    }

    func loadLastReadingPosition() {
        if let progress = book.progress {
            currentPage = Int(progress.percentage * Double(max(totalPages - 1, 0)))
        }
    }

    // MARK: - Settings
    private func loadSettings() {
        fontSize = userDefaults.double(forKey: "fontSize") == 0 ? 16 : userDefaults.double(forKey: "fontSize")
        fontFamily = userDefaults.string(forKey: "fontFamily") ?? "Inter"
        lineSpacing = userDefaults.double(forKey: "lineSpacing") == 0 ? 1.5 : userDefaults.double(forKey: "lineSpacing")
        paragraphSpacing = userDefaults.double(forKey: "paragraphSpacing") == 0 ? 16 : userDefaults.double(forKey: "paragraphSpacing")

        let appearance = NSApp.effectiveAppearance
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        readerBackgroundColor = isDark ? Color(hex: "1A1A1A") : Color(hex: "FFFFFF")
        readerTextColor = isDark ? Color(hex: "E5E2E1") : Color(hex: "1A1A1A")
    }

    var nsFont: NSFont? {
        if fontFamily == "System" {
            return NSFont.systemFont(ofSize: fontSize)
        }
        return NSFont(name: fontFamily, size: fontSize)
    }
}

// MARK: - TOC Item
struct TOCItem: Identifiable {
    let id: String
    let title: String
    let pageNumber: Int?
}
