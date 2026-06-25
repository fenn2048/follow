import SwiftUI

// MARK: - TOC View
struct TOCView: View {
    let book: Book
    @ObservedObject var viewModel: ReaderViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Table of Contents")
                    .font(.custom("Inter", size: 16).weight(.bold))
                    .foregroundColor(.followInk)

                Spacer()

                Button(action: {
                    withAnimation(.springResponse) {
                        // This view is used in an overlay, so we need to trigger the parent's state
                        // But for simplicity in this implementation, we just use dismiss if presented as sheet
                        dismiss()
                    }
                }) {
                    Image(systemName: "xmark")
                        .foregroundColor(.followSecondaryText)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .background(Color.followBackground)

            // TOC List
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if viewModel.toc.isEmpty {
                        Text("No chapters found")
                            .font(.custom("Inter", size: 14))
                            .foregroundColor(.followSecondaryText)
                            .padding(.horizontal, 24)
                    } else {
                        ForEach(viewModel.toc) { item in
                            TOCItemRow(item: item, isSelected: viewModel.currentChapter == item.id) {
                                viewModel.goToChapter(item)
                            }
                        }
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.followBackground)
    }
}

// MARK: - TOC Item Row
struct TOCItemRow: View {
    let item: TOCItem
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(item.title)
                    .font(.custom("Inter", size: 14).weight(isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .followInk : .followInk.opacity(0.8))
                    .lineLimit(1)

                Spacer()

                if let page = item.pageNumber {
                    Text("\(page + 1)")
                        .font(.custom("Inter", size: 12))
                        .foregroundColor(.followSecondaryText)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(isSelected ? Color.followSurface : Color.clear)
        }
        .buttonStyle(.plain)
    }
}
