import SwiftUI

// MARK: - TXT Reader View
struct TXTReaderView: View {
    @ObservedObject var viewModel: ReaderViewModel

    var body: some View {
        if viewModel.isLoading {
            LoadingStateView(message: "Preparing your book...")
        } else if !viewModel.txtPages.isEmpty {
            txtContentView
        } else {
            EmptyStateView(
                title: "No Content",
                message: "This text file appears to be empty.",
                systemImage: "doc.text"
            )
        }
    }

    // MARK: - TXT Content View
    private var txtContentView: some View {
        HStack(spacing: 40) {
            if viewModel.isSinglePage {
                singlePageView
            } else {
                dualPageView
            }
        }
        .background(viewModel.readerBackgroundColor)
    }

    // MARK: - Single Page View
    private var singlePageView: some View {
        txtPageView(pageIndex: viewModel.currentPage)
    }

    // MARK: - Dual Page View
    private var dualPageView: some View {
        HStack(spacing: 40) {
            txtPageView(pageIndex: viewModel.currentPage)

            if viewModel.currentPage + 1 < viewModel.txtPages.count {
                txtPageView(pageIndex: viewModel.currentPage + 1)
            } else {
                // Empty right page for the last page of the book
                Color.clear
                    .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - TXT Page View
    private func txtPageView(pageIndex: Int) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            Text(viewModel.txtPages[safe: pageIndex] ?? "")
                .font(viewModel.nsFont.map { Font($0) } ?? .custom("Inter", size: 16))
                .lineSpacing(viewModel.lineSpacing * viewModel.fontSize - viewModel.fontSize)
                .foregroundColor(viewModel.readerTextColor)
                .padding(.horizontal, 40)
                .padding(.vertical, 40)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity)
        .background(viewModel.readerBackgroundColor)
    }
}

// MARK: - Collection Safe Access
extension Collection {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
