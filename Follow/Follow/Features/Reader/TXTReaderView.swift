import SwiftUI

// MARK: - TXT Reader View
struct TXTReaderView: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        if viewModel.isLoading {
            loadingView
        } else if !viewModel.txtPages.isEmpty {
            txtContentView
        } else {
            emptyView
        }
    }

    // MARK: - Loading View
    private var loadingView: some View {
        VStack {
            ProgressView()
                .progressViewStyle(.circular)
            Text("Loading text...")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Empty View
    private var emptyView: some View {
        VStack {
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No content available")
                .font(.headline)
                .padding(.top)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - TXT Content View
    private var txtContentView: some View {
        TabView(selection: $viewModel.currentPage) {
            ForEach(0..<viewModel.txtPages.count, id: \.self) { index in
                txtPageView(content: viewModel.txtPages[index])
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .background(viewModel.backgroundColor)
    }

    // MARK: - TXT Page View
    private func txtPageView(content: String) -> some View {
        ScrollView(.vertical, showsIndicators: true) {
            Text(content)
                .font(viewModel.nsFont.map { Font($0) } ?? .body)
                .lineSpacing(viewModel.lineSpacing * viewModel.fontSize - viewModel.fontSize)
                .foregroundColor(viewModel.textColor)
                .padding(.horizontal, 40)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(viewModel.backgroundColor)
    }
}

// MARK: - TXT Text View (AppKit Bridge)
struct TXTTextView: NSViewRepresentable {
    let content: String
    let fontSize: Double
    let fontFamily: String
    let lineSpacing: Double
    let paragraphSpacing: Double
    let textColor: Color
    let backgroundColor: Color

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        let textView = NSTextView()

        // Configure text view
        textView.isEditable = false
        textView.isSelectable = true
        textView.allowsUndo = false
        textView.backgroundColor = NSColor(backgroundColor)

        // Configure scroll view
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }

        // Create attributed string
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing * fontSize - fontSize
        paragraphStyle.paragraphSpacing = paragraphSpacing

        let font: NSFont
        if fontFamily == "System" {
            font = NSFont.systemFont(ofSize: fontSize)
        } else {
            font = NSFont(name: fontFamily, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
        }

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor(textColor),
            .paragraphStyle: paragraphStyle
        ]

        let attributedString = NSAttributedString(string: content, attributes: attributes)
        textView.textStorage?.setAttributedString(attributedString)
    }
}

// MARK: - TXT Search View
struct TXTSearchView: View {
    let content: String
    @Binding var searchText: String
    @State private var searchResults: [SearchResult] = []
    @State private var currentResultIndex: Int?

    var body: some View {
        VStack(spacing: 12) {
            // Search Field
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search in text...", text: $searchText)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        performSearch()
                    }

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)

            // Results
            if !searchResults.isEmpty {
                HStack {
                    Text("\(searchResults.count) results found")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    // Navigation
                    HStack(spacing: 8) {
                        Button(action: previousResult) {
                            Image(systemName: "chevron.up")
                        }
                        .disabled(currentResultIndex == nil || currentResultIndex == 0)

                        Button(action: nextResult) {
                            Image(systemName: "chevron.down")
                        }
                        .disabled(currentResultIndex == nil || currentResultIndex == searchResults.count - 1)
                    }
                }

                // Result List
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(searchResults.indices, id: \.self) { index in
                            SearchResultRow(
                                result: searchResults[index],
                                isSelected: currentResultIndex == index
                            )
                            .onTapGesture {
                                currentResultIndex = index
                            }
                        }
                    }
                }
                .frame(maxHeight: 200)
            }
        }
    }

    private func performSearch() {
        guard !searchText.isEmpty else {
            searchResults = []
            return
        }

        let parser = TXTParser()
        searchResults = parser.searchText(searchText, in: content)
        currentResultIndex = searchResults.isEmpty ? nil : 0
    }

    private func nextResult() {
        guard let current = currentResultIndex, current < searchResults.count - 1 else { return }
        currentResultIndex = current + 1
    }

    private func previousResult() {
        guard let current = currentResultIndex, current > 0 else { return }
        currentResultIndex = current - 1
    }
}

// MARK: - Search Result Row
struct SearchResultRow: View {
    let result: SearchResult
    let isSelected: Bool

    var body: some View {
        HStack {
            if let line = result.pageNumber {
                Text("Line \(line)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(width: 60, alignment: .leading)
            }

            Text(result.previewText)
                .font(.caption)
                .lineLimit(2)
                .foregroundColor(.primary)

            Spacer()
        }
        .padding(6)
        .background(isSelected ? Color.accentColor.opacity(0.2) : Color.clear)
        .cornerRadius(4)
    }
}
