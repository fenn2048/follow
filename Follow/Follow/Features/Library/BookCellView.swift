import SwiftUI

// MARK: - Book Cell View
struct BookCellView: View {
    @ObservedObject var book: Book
    @EnvironmentObject var appState: AppState

    @State private var isHovered = false
    @State private var showingDeleteAlert = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Cover Image
            coverImage
                .frame(width: 140, height: 190)
                .cornerRadius(4) // Minimalist sharp-ish corners
                .shadow(color: .black.opacity(isHovered ? 0.15 : 0.05), radius: isHovered ? 12 : 4, y: isHovered ? 8 : 2)
                .scaleEffect(isHovered ? 1.02 : 1.0)
                .animation(.springResponse, value: isHovered)

            // Book Info
            VStack(alignment: .leading, spacing: 4) {
                Text(book.wrappedTitle)
                    .font(.custom("Inter", size: 14).weight(.medium))
                    .lineLimit(2)
                    .foregroundColor(.followInk)

                Text(book.wrappedAuthor)
                    .font(.custom("Inter", size: 12))
                    .foregroundColor(.followSecondaryText)
                    .lineLimit(1)

                // Progress Indicator (Subtle line at the bottom of the info)
                if book.readingPercentage > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Rectangle()
                                .fill(Color.followSurface)
                                .frame(height: 2)

                            Rectangle()
                                .fill(Color.followAccent)
                                .frame(width: geo.size.width * CGFloat(book.readingPercentage), height: 2)
                        }
                    }
                    .frame(height: 2)
                    .padding(.top, 4)
                }
            }
            .frame(width: 140, alignment: .leading)
        }
        .padding(8)
        .background(isHovered ? Color.followSurface : Color.clear)
        .cornerRadius(8)
        .onHover { hovering in
            withAnimation(.springResponse) {
                isHovered = hovering
            }
        }
    }

    // MARK: - Cover Image
    private var coverImage: some View {
        Group {
            if let coverImage = book.coverImage {
                coverImage
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                defaultCover
            }
        }
    }

    private var defaultCover: some View {
        ZStack {
            Color.followSurface

            VStack(spacing: 12) {
                Image(systemName: book.wrappedFormat.icon)
                    .font(.system(size: 32))
                    .foregroundColor(.followSecondaryText.opacity(0.5))

                Text(book.wrappedTitle)
                    .font(.custom("Inter", size: 12).weight(.semibold))
                    .foregroundColor(.followSecondaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 12)
            }
        }
    }
}
