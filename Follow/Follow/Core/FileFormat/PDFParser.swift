import Foundation
import PDFKit

// MARK: - PDF Parser
class PDFParser: BookParser {

    // MARK: - Validation
    func validateFile(at url: URL) -> Bool {
        guard url.pathExtension.lowercased() == "pdf" else {
            return false
        }

        guard let document = PDFDocument(url: url) else {
            return false
        }

        return document.pageCount > 0
    }

    // MARK: - Metadata Extraction
    func parseMetadata(from url: URL) async throws -> BookMetadata {
        guard let document = PDFDocument(url: url) else {
            throw BookParserError.parsingFailed("Cannot open PDF file")
        }

        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = attributes[.size] as? Int64 ?? 0

        let title = document.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String
            ?? url.deletingPathExtension().lastPathComponent
        let author = document.documentAttributes?[PDFDocumentAttribute.authorAttribute] as? String

        return BookMetadata(
            title: title,
            author: author,
            format: .pdf,
            fileSize: fileSize,
            pageCount: document.pageCount
        )
    }

    // MARK: - Cover Extraction
    func extractCover(from url: URL) async throws -> Data? {
        guard let document = PDFDocument(url: url),
              let firstPage = document.page(at: 0) else {
            return nil
        }

        let pageRect = firstPage.bounds(for: .mediaBox)
        let scale: CGFloat = 2.0
        let scaledSize = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)

        // Create thumbnail
        if let thumbnail = firstPage.thumbnail(of: scaledSize, for: .mediaBox) {
            let image = NSImage(size: scaledSize)
            image.lockFocus()
            thumbnail.draw(in: NSRect(origin: .zero, size: scaledSize))
            image.unlockFocus()

            if let tiffData = image.tiffRepresentation,
               let bitmapRep = NSBitmapImageRep(data: tiffData) {
                return bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8])
            }
        }

        return nil
    }

    // MARK: - Table of Contents
    func extractTableOfContents(from url: URL) async throws -> [TableOfContentsItem] {
        guard let document = PDFDocument(url: url) else {
            throw BookParserError.parsingFailed("Cannot open PDF file")
        }

        var tocItems: [TableOfContentsItem] = []

        // Try to get outline from PDF
        if let outlineRoot = document.outlineRoot {
            extractOutlineItems(from: outlineRoot, into: &tocItems, chapterIndex: 0)
        }

        // If no outline, create basic page-based TOC
        if tocItems.isEmpty {
            let pageCount = document.pageCount
            let interval = max(1, pageCount / 20) // Create entry every ~5% of pages

            for i in stride(from: 0, to: pageCount, by: interval) {
                let item = TableOfContentsItem(
                    title: "Page \(i + 1)",
                    level: 0,
                    pageNumber: i,
                    chapterIndex: i
                )
                tocItems.append(item)
            }
        }

        return tocItems
    }

    private func extractOutlineItems(from outline: PDFOutline, into items: inout [TableOfContentsItem], chapterIndex: Int) {
        guard let label = outline.label else { return }

        let pageNumber = outline.destination?.page.flatMap { page -> Int? in
            guard let document = page.document else { return nil }
            return document.index(for: page)
        } ?? nil

        let item = TableOfContentsItem(
            title: label,
            level: outline.level,
            pageNumber: pageNumber,
            chapterIndex: chapterIndex
        )
        items.append(item)

        // Recursively extract children
        for i in 0..<outline.numberOfChildren {
            if let child = outline.child(at: i) {
                extractOutlineItems(from: child, into: &items, chapterIndex: items.count)
            }
        }
    }

    // MARK: - Total Progress Units
    func getTotalProgressUnits(from url: URL) async throws -> Int {
        guard let document = PDFDocument(url: url) else {
            throw BookParserError.parsingFailed("Cannot open PDF file")
        }
        return document.pageCount
    }

    // MARK: - Text Content Extraction
    func extractTextContent(from url: URL) async throws -> String {
        guard let document = PDFDocument(url: url) else {
            throw BookParserError.parsingFailed("Cannot open PDF file")
        }

        var fullText = ""
        for i in 0..<document.pageCount {
            if let page = document.page(at: i),
               let pageText = page.string {
                fullText += pageText + "\n"
            }
        }

        return fullText
    }

    // MARK: - Page Content
    func extractPageContent(at pageIndex: Int, from document: PDFDocument) -> String? {
        guard let page = document.page(at: pageIndex) else {
            return nil
        }
        return page.string
    }

    // MARK: - Search in PDF
    func searchText(_ searchText: String, in document: PDFDocument) -> [SearchResult] {
        var results: [SearchResult] = []

        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }

            let selections = page.findString(searchText, withOptions: [.caseInsensitive])

            for selection in selections {
                guard let selectionString = selection.string else { continue }

                // Get context around the match
                let pageText = page.string ?? ""
                if let range = pageText.range(of: selectionString) {
                    let result = SearchResult(
                        pageNumber: i,
                        chapterIndex: nil,
                        context: pageText,
                        matchRange: range
                    )
                    results.append(result)
                }
            }
        }

        return results
    }

    // MARK: - Annotation Helpers
    func addHighlightAnnotation(
        to page: PDFPage,
        selection: PDFSelection,
        color: NSColor,
        note: String?
    ) -> PDFAnnotation {
        let bounds = selection.bounds(for: page)
        let annotation = PDFAnnotation(
            bounds: bounds,
            forType: .highlight,
            withProperties: nil
        )

        annotation.color = color
        annotation.contents = note

        page.addAnnotation(annotation)
        return annotation
    }

    func removeHighlightAnnotation(_ annotation: PDFAnnotation, from page: PDFPage) {
        page.removeAnnotation(annotation)
    }
}
