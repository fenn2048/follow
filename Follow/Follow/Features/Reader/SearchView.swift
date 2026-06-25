import SwiftUI

// MARK: - Search View
struct SearchView: View {
    @Binding var searchText: String
    let searchResults: [SearchResult]
    let onSelect: (SearchResult) -> Void

    @State private var currentResultIndex: Int?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Search Bar
            searchBar

            // Results
            if !searchText.isEmpty {
                if searchResults.isEmpty {
                    noResultsView
                } else {
                    resultsList
                }
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            isSearchFocused = true
        }
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)

            TextField("Search in book...", text: $searchText)
                .textFieldStyle(.plain)
                .focused($isSearchFocused)
                .onSubmit {
                    // Search is triggered by binding
                }

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            // Result count
            if !searchResults.isEmpty {
                Text("\(searchResults.count) results")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - No Results View
    private var noResultsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text("No results found")
                .font(.headline)
            Text("Try different keywords")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }

    // MARK: - Results List
    private var resultsList: some View {
        VStack(spacing: 0) {
            // Navigation Controls
            HStack {
                Text("\(currentResultIndex.map { $0 + 1 } ?? 0) of \(searchResults.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                HStack(spacing: 8) {
                    Button(action: previousResult) {
                        Image(systemName: "chevron.up")
                    }
                    .disabled(currentResultIndex == nil || currentResultIndex == 0)
                    .buttonStyle(.plain)

                    Button(action: nextResult) {
                        Image(systemName: "chevron.down")
                    }
                    .disabled(currentResultIndex == nil || currentResultIndex == searchResults.count - 1)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(NSColor.windowBackgroundColor))

            Divider()

            // Results
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(searchResults.indices, id: \.self) { index in
                            SearchResultRowView(
                                result: searchResults[index],
                                isSelected: currentResultIndex == index,
                                searchText: searchText
                            )
                            .id(index)
                            .onTapGesture {
                                currentResultIndex = index
                                onSelect(searchResults[index])
                            }
                        }
                    }
                }
                .onChange(of: currentResultIndex) { newIndex in
                    if let index = newIndex {
                        withAnimation {
                            proxy.scrollTo(index, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Navigation
    private func nextResult() {
        guard let current = currentResultIndex, current < searchResults.count - 1 else { return }
        currentResultIndex = current + 1
        onSelect(searchResults[currentResultIndex!])
    }

    private func previousResult() {
        guard let current = currentResultIndex, current > 0 else { return }
        currentResultIndex = current - 1
        onSelect(searchResults[currentResultIndex!])
    }
}

// MARK: - Search Result Row View
struct SearchResultRowView: View {
    let result: SearchResult
    let isSelected: Bool
    let searchText: String

    var body: some View {
        HStack(spacing: 12) {
            // Page/Location indicator
            VStack {
                if let page = result.pageNumber {
                    Text("P\(page + 1)")
                        .font(.caption)
                        .fontWeight(.medium)
                } else if let chapter = result.chapterIndex {
                    Text("Ch\(chapter + 1)")
                        .font(.caption)
                        .fontWeight(.medium)
                }
            }
            .frame(width: 40)
            .foregroundColor(.accentColor)

            // Content
            VStack(alignment: .leading, spacing: 4) {
                // Highlighted text
                highlightedText(result.previewText, searchText: searchText)
                    .font(.body)
                    .lineLimit(3)

                // Context
                if result.context != result.previewText {
                    Text(result.context)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer()
        }
        .padding(12)
        .background(isSelected ? Color.accentColor.opacity(0.15) : Color.clear)
        .contentShape(Rectangle())
    }

    // MARK: - Highlighted Text
    private func highlightedText(_ text: String, searchText: String) -> some View {
        let parts = text.components(separatedBy: searchText)

        return parts.enumerated().reduce(Text("")) { result, element in
            let (index, part) = element
            if index > 0 {
                return result + Text(searchText).foregroundColor(.accentColor).bold() + Text(part)
            } else {
                return result + Text(part)
            }
        }
    }
}

// MARK: - Search Panel
struct SearchPanel: View {
    @Binding var isPresented: Bool
    @Binding var searchText: String
    let searchResults: [SearchResult]
    let onSelect: (SearchResult) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Search")
                    .font(.headline)
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            // Search View
            SearchView(
                searchText: $searchText,
                searchResults: searchResults,
                onSelect: { result in
                    onSelect(result)
                    isPresented = false
                }
            )
        }
        .frame(height: 400)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - Search Preview
struct SearchView_Previews: PreviewProvider {
    static var previews: some View {
        let sampleResults = [
            SearchResult(
                pageNumber: 10,
                chapterIndex: nil,
                context: "This is a sample text with the search term included for preview purposes",
                matchRange: ("" as NSString).range(of: "search"),
                previewText: "...with the search term included..."
            ),
            SearchResult(
                pageNumber: 25,
                chapterIndex: nil,
                context: "Another occurrence of the search term in a different context",
                matchRange: ("" as NSString).range(of: "search"),
                previewText: "...occurrence of the search term..."
            )
        ]

        SearchView(
            searchText: .constant("search"),
            searchResults: sampleResults,
            onSelect: { _ in }
        )
        .frame(width: 400, height: 500)
    }
}
