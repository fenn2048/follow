import SwiftUI
import PDFKit

// MARK: - PDF Reader View
struct PDFReaderView: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        if viewModel.isLoading {
            loadingView
        } else if let document = viewModel.pdfDocument {
            pdfView(document: document)
        } else {
            errorView
        }
    }

    // MARK: - Loading View
    private var loadingView: some View {
        VStack {
            ProgressView()
                .progressViewStyle(.circular)
            Text("Loading PDF...")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Error View
    private var errorView: some View {
        VStack {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("Failed to load PDF")
                .font(.headline)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - PDF View
    private func pdfView(document: PDFDocument) -> some View {
        PDFKitView(
            document: document,
            currentPage: $viewModel.currentPage,
            isSinglePage: $viewModel.isSinglePage,
            backgroundColor: viewModel.readerBackgroundColor
        )
    }
}

// MARK: - PDFKit View (AppKit Bridge)
struct PDFKitView: NSViewRepresentable {
    let document: PDFDocument
    @Binding var currentPage: Int
    @Binding var isSinglePage: Bool
    let backgroundColor: Color

    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = isSinglePage ? .singlePage : .twoUp
        pdfView.displayDirection = .horizontal
        pdfView.backgroundColor = NSColor(backgroundColor)

        // Enable page shadow
        pdfView.displaysPageBreaks = true

        // Set delegate
        pdfView.delegate = context.coordinator

        return pdfView
    }

    func updateNSView(_ pdfView: PDFView, context: Context) {
        // Update display mode
        pdfView.displayMode = isSinglePage ? .singlePage : .twoUp

        // Update background color
        pdfView.backgroundColor = NSColor(backgroundColor)

        // Navigate to current page
        if let page = document.page(at: currentPage) {
            pdfView.go(to: page)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Coordinator
    class Coordinator: NSObject, PDFViewDelegate {
        var parent: PDFKitView

        init(_ parent: PDFKitView) {
            self.parent = parent
        }

        func pdfViewPageChanged(_ notification: Notification) {
            guard let pdfView = notification.object as? PDFView,
                  let currentPage = pdfView.currentPage,
                  let document = pdfView.document else {
                return
            }

            let pageIndex = document.index(for: currentPage)
            DispatchQueue.main.async {
                self.parent.currentPage = pageIndex
            }
        }
    }
}

// MARK: - PDF Thumbnail View
struct PDFThumbnailView: View {
    let document: PDFDocument
    let currentPage: Int
    let onPageSelect: (Int) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<document.pageCount, id: \.self) { index in
                    thumbnail(for: index)
                        .onTapGesture {
                            onPageSelect(index)
                        }
                }
            }
            .padding(.horizontal)
        }
        .frame(height: 80)
    }

    private func thumbnail(for pageIndex: Int) -> some View {
        Group {
            if let page = document.page(at: pageIndex) {
                let thumbnail = page.thumbnail(of: CGSize(width: 60, height: 80), for: .mediaBox)

                Image(nsImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 60, height: 80)
                    .border(
                        currentPage == pageIndex ? Color.accentColor : Color.clear,
                        width: 2
                    )
            }
        }
    }
}

// MARK: - PDF Search Result View
struct PDFSearchResultView: View {
    let result: SearchResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                if let page = result.pageNumber {
                    Text("Page \(page + 1)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Text(result.previewText)
                    .font(.body)
                    .lineLimit(3)
                    .foregroundColor(.primary)
            }
            .padding(8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - PDF Annotation View
struct PDFAnnotationView: View {
    let page: PDFPage
    let highlights: [Highlight]
    let onHighlightTap: (Highlight) -> Void

    var body: some View {
        GeometryReader { geometry in
            ForEach(highlights) { highlight in
                highlightOverlay(for: highlight, in: geometry.size)
                    .onTapGesture {
                        onHighlightTap(highlight)
                    }
            }
        }
    }

    private func highlightOverlay(for highlight: Highlight, in size: CGSize) -> some View {
        // This is a simplified representation
        // In a real implementation, you would map highlight coordinates to view coordinates
        Rectangle()
            .fill(highlight.highlightColor.color)
            .frame(width: size.width, height: 20)
            .position(x: size.width / 2, y: CGFloat(highlight.rangeStart) / CGFloat(page.string?.count ?? 1) * size.height)
    }
}
