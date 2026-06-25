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
        .background(Color.followBackground)
        .onAppear {
            isSearchFocused = true
        }
    }

    // MARK: - Search Bar
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.followSecondaryText)

            TextField("Search in book...", text: $searchText)
                .textFieldStyle(.plain)
                .focused($isSearchFocused)
                .font(.custom("Inter", size: 14))

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.followSecondaryText)
                }
                .buttonStyle(.plain)
            }

            // Result count
            if !searchResults.isEmpty {
                Text("\(searchResults.count) results")
                    .font(.custom("Inter", size: 12))
                    .foregroundColor(.followSecondaryText)
            }
        }
        .padding(12)
        .background(Color.followSurface)
        .cornerRadius(8)
        .padding(12)
    }

    // MARK: - No Results View
    private var noResultsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 32))
                .foregroundColor(.followSecondaryText)
            Text("No results found")
                .font(.custom("Inter", size: 16).weight(.semibold))
                .foregroundColor(.followInk)
            Text("Try different keywords")
                .font(.custom("Inter", size: 13))
                .foregroundColor(.followSecondaryText)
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
                    .font(.custom("Inter", size: 12))
                    .foregroundColor(.followSecondaryText)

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
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.followSurface)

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
                        .font(.custom("Inter", size: 12).weight(.medium))
                } else if let chapter = result.chapterIndex {
                    Text("Ch\(chapter + 1)")
                        .font(.custom("Inter", size: 12).weight(.medium))
                }
            }
            .frame(width: 40)
            .foregroundColor(.followAccent)

            // Content
            VStack(alignment: .leading, spacing: 4) {
                // Highlighted text
                highlightedText(result.previewText, searchText: searchText)
                    .font(.custom("Inter", size: 14))
                    .lineLimit(3)
                    .foregroundColor(.followInk)

                // Context
                if result.context != result.previewText {
                    Text(result.context)
                        .font(.custom("Inter", size: 12))
                        .foregroundColor(.followSecondaryText)
                        .lineLimit(2)
                }
            }

            Spacer()
        }
        .padding(16)
        .background(isSelected ? Color.followAccent.opacity(0.1) : Color.clear)
        .contentShape(Rectangle())
    }

    // MARK: - Highlighted Text
    private func highlightedText(_ text: String, searchText: String) -> some View {
        let parts = text.components(separatedBy: searchText)

        return parts.enumerated().reduce(Text("")) { result, element in
            let (index, part) = element
            if index > 0 {
                return result + Text(searchText).foregroundColor(.followAccent).bold() + Text(part)
            } else {
                return result + Text(part)
            }
        }
    }
}
