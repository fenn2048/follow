import SwiftUI
import Combine
import PDFKit

// MARK: - Reader View Model
@MainActor
class ReaderViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var currentPage: Int = 0
    @Published var totalPages: Int = 1
    @Published var percentage: Double = 0.0
    @Published var isLoading = true
    @Published var searchText = ""
    @Published var searchResults: [SearchResult] = []
    @Published var tableOfContents: [TableOfContentsItem] = []
    @Published var currentTOCItem: TableOfContentsItem?

    // MARK: - Reader Settings
    @Published var fontSize: Double = 16
    @Published var fontFamily: String = "System"
    @Published var lineSpacing: Double = 1.5
    @Published var paragraphSpacing: Double = 8
    @Published var backgroundColor: Color = .white
    @Published var textColor: Color = .black
    @Published var isSinglePage: Bool = true

    // MARK: - Content
    @Published var pdfDocument: PDFDocument?
    @Published var epubContent: String = ""
    @Published var txtContent: String = ""
    @Published var txtPages: [String] = []

    // MARK: - Computed Properties
    var readerBackgroundColor: Color {
        backgroundColor
    }

    var nsFont: NSFont {
        if fontFamily == "System" {
            return NSFont.systemFont(ofSize: fontSize)
        }
        return NSFont(name: fontFamily, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
    }

    // MARK: - Private Properties
    let book: Book
    private var cancellables = Set<AnyCancellable>()
    private let fontManager = FontManager.shared

    // MARK: - Initialization
    init(book: Book) {
        self.book = book

        // Load saved settings
        fontSize = UserDefaults.standard.double(forKey: "fontSize") == 0 ? 16 : UserDefaults.standard.double(forKey: "fontSize")
        fontFamily = UserDefaults.standard.string(forKey: "fontFamily") ?? "System"
        lineSpacing = UserDefaults.standard.double(forKey: "lineSpacing") == 0 ? 1.5 : UserDefaults.standard.double(forKey: "lineSpacing")
        paragraphSpacing = UserDefaults.standard.double(forKey: "paragraphSpacing") == 0 ? 8 : UserDefaults.standard.double(forKey: "paragraphSpacing")

        setupSettingsObserver()
        loadBook()
    }

    // MARK: - Setup
    private func setupSettingsObserver() {
        $fontSize
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveSettings()
                self?.recalculatePages()
            }
            .store(in: &cancellables)

        $lineSpacing
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveSettings()
                self?.recalculatePages()
            }
            .store(in: &cancellables)

        $paragraphSpacing
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.saveSettings()
                self?.recalculatePages()
            }
            .store(in: &cancellables)
    }

    // MARK: - Load Book
    private func loadBook() {
        Task {
            isLoading = true

            switch book.wrappedFormat {
            case .pdf:
                await loadPDF()
            case .epub:
                await loadEPUB()
            case .txt:
                await loadTXT()
            }

            loadTableOfContents()
            isLoading = false
        }
    }

    // MARK: - Load PDF
    private func loadPDF() async {
        guard let document = PDFDocument(url: book.fileURL) else {
            return
        }

        pdfDocument = document
        totalPages = document.pageCount

        // Restore reading position
        if let progress = book.progress {
            currentPage = Int(progress.pageNumber)
        }
    }

    // MARK: - Load EPUB
    private func loadEPUB() async {
        // EPUB loading would use Readium here
        // For now, placeholder implementation
        epubContent = "EPUB Content"
        totalPages = 100

        if let progress = book.progress {
            currentPage = Int(progress.chapterIndex)
        }
    }

    // MARK: - Load TXT
    private func loadTXT() async {
        do {
            txtContent = try String(contentsOf: book.fileURL, encoding: .utf8)
            recalculatePages()

            if let progress = book.progress {
                let offset = Int(progress.characterOffset)
                currentPage = pageForCharacterOffset(offset)
            }
        } catch {
            print("Failed to load TXT: \(error)")
        }
    }

    // MARK: - Recalculate Pages
    private func recalculatePages() {
        switch book.wrappedFormat {
        case .txt:
            let pageSize = calculateTXTPageSize()
            txtPages = splitTXTIntoPages(pageSize: pageSize)
            totalPages = txtPages.count
        case .pdf:
            totalPages = pdfDocument?.pageCount ?? 1
        default:
            break
        }

        updatePercentage()
    }

    private func calculateTXTPageSize() -> Int {
        // Estimate characters per page based on font settings
        let charsPerLine = Int(600 / (fontSize * 0.6))
        let linesPerPage = Int(800 / (fontSize * lineSpacing))
        return charsPerLine * linesPerPage
    }

    private func splitTXTIntoPages(pageSize: Int) -> [String] {
        var pages: [String] = []
        var currentIndex = txtContent.startIndex

        while currentIndex < txtContent.endIndex {
            let endIndex = txtContent.index(currentIndex, offsetBy: pageSize, limitedBy: txtContent.endIndex) ?? txtContent.endIndex
            let page = String(txtContent[currentIndex..<endIndex])
            pages.append(page)
            currentIndex = endIndex
        }

        return pages.isEmpty ? [""] : pages
    }

    // MARK: - Load Table of Contents
    private func loadTableOfContents() {
        Task {
            let parser = BookParserFactory.parser(for: book.wrappedFormat)
            do {
                tableOfContents = try await parser.extractTableOfContents(from: book.fileURL)
            } catch {
                print("Failed to load TOC: \(error)")
            }
        }
    }

    // MARK: - Navigation
    func nextPage() {
        if currentPage < totalPages - 1 {
            currentPage += 1
            updatePercentage()
            updateTOCItem()
            saveReadingProgress()
        }
    }

    func previousPage() {
        if currentPage > 0 {
            currentPage -= 1
            updatePercentage()
            updateTOCItem()
            saveReadingProgress()
        }
    }

    func goToPage(_ page: Int) {
        let targetPage = min(max(0, page), totalPages - 1)
        currentPage = targetPage
        updatePercentage()
        updateTOCItem()
        saveReadingProgress()
    }

    func navigateToItem(_ item: TableOfContentsItem) {
        if let pageNumber = item.pageNumber {
            goToPage(pageNumber)
        } else {
            goToPage(item.chapterIndex)
        }
    }

    func navigateToSearchResult(_ result: SearchResult) {
        if let pageNumber = result.pageNumber {
            goToPage(pageNumber)
        } else if let chapterIndex = result.chapterIndex {
            goToPage(chapterIndex)
        }
    }

    // MARK: - Update Percentage
    private func updatePercentage() {
        percentage = totalPages > 0 ? Double(currentPage) / Double(totalPages) : 0
    }

    // MARK: - Update TOC Item
    private func updateTOCItem() {
        currentTOCItem = tableOfContents.last { item in
            if let pageNumber = item.pageNumber {
                return pageNumber <= currentPage
            }
            return item.chapterIndex <= currentPage
        }
    }

    // MARK: - Search
    func performSearch() {
        guard !searchText.isEmpty else {
            searchResults = []
            return
        }

        Task {
            switch book.wrappedFormat {
            case .pdf:
                if let document = pdfDocument {
                    let parser = PDFParser()
                    searchResults = parser.searchText(searchText, in: document)
                }
            case .txt:
                let parser = TXTParser()
                searchResults = parser.searchText(searchText, in: txtContent)
            case .epub:
                // EPUB search would be implemented with Readium
                searchResults = []
            }
        }
    }

    // MARK: - Save/Load Progress
    func saveReadingProgress() {
        guard let progress = book.progress else { return }

        switch book.wrappedFormat {
        case .pdf:
            progress.updatePDFProgress(pageNumber: currentPage, totalPages: totalPages)
        case .epub:
            progress.updateEPUBProgress(chapterIndex: currentPage, percentage: percentage)
        case .txt:
            let offset = characterOffsetForPage(currentPage)
            progress.updateTXTProgress(characterOffset: offset, totalCharacters: txtContent.count)
        }

        PersistenceController.shared.save()
    }

    func loadLastReadingPosition() {
        guard let progress = book.progress else { return }

        switch book.wrappedFormat {
        case .pdf:
            currentPage = Int(progress.pageNumber)
        case .epub:
            currentPage = Int(progress.chapterIndex)
        case .txt:
            let offset = Int(progress.characterOffset)
            currentPage = pageForCharacterOffset(offset)
        }

        updatePercentage()
        updateTOCItem()
    }

    // MARK: - TXT Helpers
    private func characterOffsetForPage(_ page: Int) -> Int {
        let pageSize = calculateTXTPageSize()
        return page * pageSize
    }

    private func pageForCharacterOffset(_ offset: Int) -> Int {
        let pageSize = calculateTXTPageSize()
        return pageSize > 0 ? offset / pageSize : 0
    }

    // MARK: - Save Settings
    private func saveSettings() {
        UserDefaults.standard.set(fontSize, forKey: "fontSize")
        UserDefaults.standard.set(fontFamily, forKey: "fontFamily")
        UserDefaults.standard.set(lineSpacing, forKey: "lineSpacing")
        UserDefaults.standard.set(paragraphSpacing, forKey: "paragraphSpacing")
    }

    // MARK: - Highlight Management
    func addHighlight(text: String, colorIndex: Int) {
        let context = PersistenceController.shared.container.viewContext

        let highlight = Highlight.create(
            in: context,
            bookID: book.id,
            selectedText: text,
            note: nil,
            colorIndex: colorIndex,
            rangeStart: 0,
            rangeEnd: text.count
        )

        book.addHighlight(highlight)
        PersistenceController.shared.save()
    }

    func removeHighlight(_ highlight: Highlight) {
        book.removeHighlight(highlight)
        PersistenceController.shared.save()
    }

    // MARK: - Note Management
    func addNote(content: String) {
        let context = PersistenceController.shared.container.viewContext

        let note = Note.create(
            in: context,
            bookID: book.id,
            content: content
        )

        PersistenceController.shared.save()
    }
}
