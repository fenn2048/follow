import Foundation

// MARK: - TXT Parser
class TXTParser: BookParser {

    // MARK: - Constants
    private let defaultPageSize = 2000 // Characters per page
    private let encoding: String.Encoding = .utf8

    // MARK: - Validation
    func validateFile(at url: URL) -> Bool {
        guard url.pathExtension.lowercased() == "txt" || url.pathExtension.lowercased() == "text" else {
            return false
        }

        // Try to read the file
        guard let _ = try? String(contentsOf: url, encoding: encoding) else {
            return false
        }

        return true
    }

    // MARK: - Metadata Extraction
    func parseMetadata(from url: URL) async throws -> BookMetadata {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = attributes[.size] as? Int64 ?? 0

        let title = url.deletingPathExtension().lastPathComponent
        let content = try String(contentsOf: url, encoding: encoding)

        let characterCount = content.count
        let estimatedPages = max(1, characterCount / defaultPageSize)

        return BookMetadata(
            title: title,
            author: nil,
            format: .txt,
            fileSize: fileSize,
            pageCount: estimatedPages
        )
    }

    // MARK: - Cover Extraction
    func extractCover(from url: URL) async throws -> Data? {
        // TXT files don't have covers, generate a default one
        let title = url.deletingPathExtension().lastPathComponent
        return generateDefaultCover(title: title)
    }

    private func generateDefaultCover(title: String) -> Data? {
        let size = CGSize(width: 300, height: 400)
        let image = NSImage(size: size)

        image.lockFocus()
        let context = NSGraphicsContext.current?.cgContext

        // Background
        context?.setFillColor(NSColor.systemBlue.withAlphaComponent(0.3).cgColor)
        context?.fill(CGRect(origin: .zero, size: size))

        // Border
        context?.setStrokeColor(NSColor.systemBlue.cgColor)
        context?.setLineWidth(4)
        context?.stroke(CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2))

        // Title text
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 24),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraphStyle
        ]

        let titleSize = (title as NSString).size(withAttributes: titleAttributes)
        let titleRect = CGRect(
            x: (size.width - titleSize.width) / 2,
            y: (size.height - titleSize.height) / 2,
            width: titleSize.width,
            height: titleSize.height
        )

        (title as NSString).draw(in: titleRect, withAttributes: titleAttributes)

        // Format label
        let formatAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: paragraphStyle
        ]

        let formatText = "TXT"
        let formatSize = (formatText as NSString).size(withAttributes: formatAttributes)
        let formatRect = CGRect(
            x: (size.width - formatSize.width) / 2,
            y: 20,
            width: formatSize.width,
            height: formatSize.height
        )

        (formatText as NSString).draw(in: formatRect, withAttributes: formatAttributes)

        image.unlockFocus()

        if let tiffData = image.tiffRepresentation,
           let bitmapRep = NSBitmapImageRep(data: tiffData) {
            return bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8])
        }

        return nil
    }

    // MARK: - Table of Contents
    func extractTableOfContents(from url: URL) async throws -> [TableOfContentsItem] {
        // TXT files don't have a table of contents
        return []
    }

    // MARK: - Total Progress Units
    func getTotalProgressUnits(from url: URL) async throws -> Int {
        let content = try String(contentsOf: url, encoding: encoding)
        return content.count
    }

    // MARK: - Text Content Extraction
    func extractTextContent(from url: URL) async throws -> String {
        return try String(contentsOf: url, encoding: encoding)
    }

    // MARK: - Page-based Content
    func extractPages(from url: URL, charactersPerPage: Int? = nil) async throws -> [String] {
        let content = try String(contentsOf: url, encoding: encoding)
        let pageSize = charactersPerPage ?? defaultPageSize

        var pages: [String] = []
        var currentIndex = content.startIndex

        while currentIndex < content.endIndex {
            let endIndex = content.index(currentIndex, offsetBy: pageSize, limitedBy: content.endIndex) ?? content.endIndex
            let pageContent = String(content[currentIndex..<endIndex])
            pages.append(pageContent)
            currentIndex = endIndex
        }

        return pages.isEmpty ? [""] : pages
    }

    // MARK: - Character Offset Helpers
    func characterOffset(forPage page: Int, charactersPerPage: Int? = nil) -> Int {
        let pageSize = charactersPerPage ?? defaultPageSize
        return page * pageSize
    }

    func page(forCharacterOffset offset: Int, charactersPerPage: Int? = nil) -> Int {
        let pageSize = charactersPerPage ?? defaultPageSize
        return offset / pageSize
    }

    // MARK: - Search
    func searchText(_ searchText: String, in content: String) -> [SearchResult] {
        var results: [SearchResult] = []
        let searchLower = searchText.lowercased()
        let contentLower = content.lowercased()

        var searchStartIndex = contentLower.startIndex

        while searchStartIndex < contentLower.endIndex,
              let range = contentLower.range(of: searchLower, range: searchStartIndex..<contentLower.endIndex) {
            let result = SearchResult(
                pageNumber: nil,
                chapterIndex: nil,
                context: content,
                matchRange: range
            )
            results.append(result)

            searchStartIndex = range.upperBound
        }

        return results
    }

    // MARK: - Line Number Helpers
    func lineNumber(for characterOffset: Int, in content: String) -> Int {
        let index = content.index(content.startIndex, offsetBy: min(characterOffset, content.count))
        let textUpToOffset = String(content[content.startIndex..<index])
        return textUpToOffset.components(separatedBy: .newlines).count
    }

    func characterOffset(for lineNumber: Int, in content: String) -> Int {
        let lines = content.components(separatedBy: .newlines)
        guard lineNumber > 0 && lineNumber <= lines.count else { return 0 }

        var offset = 0
        for i in 0..<(lineNumber - 1) {
            offset += lines[i].count + 1 // +1 for newline
        }
        return offset
    }
}
