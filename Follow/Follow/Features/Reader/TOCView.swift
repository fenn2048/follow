import SwiftUI

// MARK: - Table of Contents View
struct TOCView: View {
    let items: [TableOfContentsItem]
    let currentItem: TableOfContentsItem?
    let onSelect: (TableOfContentsItem) -> Void

    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            header

            // Search
            if items.count > 10 {
                searchField
            }

            // Content
            if filteredItems.isEmpty {
                emptyState
            } else {
                tocList
            }
        }
    }

    // MARK: - Header
    private var header: some View {
        HStack {
            Text("Table of Contents")
                .font(.headline)
            Spacer()
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Search Field
    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
            TextField("Search...", text: $searchText)
                .textFieldStyle(.plain)
        }
        .padding(8)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(8)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack {
            Spacer()
            Image(systemName: "list.bullet")
                .font(.system(size: 32))
                .foregroundColor(.secondary)
            Text("No Table of Contents")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
        }
    }

    // MARK: - TOC List
    private var tocList: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(filteredItems) { item in
                    tocRow(item: item)
                }
            }
        }
    }

    // MARK: - TOC Row
    private func tocRow(item: TableOfContentsItem) -> some View {
        Button(action: { onSelect(item) }) {
            HStack {
                // Indentation
                if item.level > 0 {
                    Spacer()
                        .frame(width: CGFloat(item.level) * 16)
                }

                // Title
                Text(item.title)
                    .font(.system(size: 13))
                    .foregroundColor(currentItem?.id == item.id ? .accentColor : .primary)
                    .lineLimit(2)

                Spacer()

                // Page Number
                if let page = item.pageNumber {
                    Text("\(page + 1)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Current indicator
                if currentItem?.id == item.id {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 6))
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .background(
                currentItem?.id == item.id
                    ? Color.accentColor.opacity(0.1)
                    : Color.clear
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Filtered Items
    private var filteredItems: [TableOfContentsItem] {
        if searchText.isEmpty {
            return items
        }
        return items.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
    }
}

// MARK: - TOC Sidebar
struct TOCSidebar: View {
    let items: [TableOfContentsItem]
    let currentItem: TableOfContentsItem?
    let onSelect: (TableOfContentsItem) -> Void
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Close Button
            HStack {
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .padding(8)
            }

            // TOC Content
            TOCView(
                items: items,
                currentItem: currentItem,
                onSelect: { item in
                    onSelect(item)
                    isPresented = false
                }
            )
        }
        .frame(width: 280)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - TOC Preview
struct TOCView_Previews: PreviewProvider {
    static var previews: some View {
        let sampleItems = [
            TableOfContentsItem(title: "Chapter 1: Introduction", level: 0, pageNumber: 0, chapterIndex: 0),
            TableOfContentsItem(title: "1.1 Background", level: 1, pageNumber: 2, chapterIndex: 0),
            TableOfContentsItem(title: "1.2 Purpose", level: 1, pageNumber: 5, chapterIndex: 0),
            TableOfContentsItem(title: "Chapter 2: Main Content", level: 0, pageNumber: 10, chapterIndex: 1),
            TableOfContentsItem(title: "2.1 Overview", level: 1, pageNumber: 12, chapterIndex: 1),
        ]

        TOCView(
            items: sampleItems,
            currentItem: sampleItems[0],
            onSelect: { _ in }
        )
        .frame(width: 280, height: 400)
    }
}
