import SwiftUI

// MARK: - Empty State View
struct EmptyStateView: View {
    let title: String
    let message: String
    let systemImage: String
    var actionTitle: String?
    var action: (() -> Void)?

    init(
        title: String,
        message: String,
        systemImage: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: systemImage)
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            VStack(spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Empty State Presets
extension EmptyStateView {
    static func emptyLibrary(action: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            title: "Your Library is Empty",
            message: "Drag and drop EPUB, PDF, or TXT files here to add books",
            systemImage: "books.vertical",
            actionTitle: "Import Books",
            action: action
        )
    }

    static func emptyNotes() -> EmptyStateView {
        EmptyStateView(
            title: "No Notes Yet",
            message: "Highlight text while reading to add notes",
            systemImage: "note.text"
        )
    }

    static func emptySearch() -> EmptyStateView {
        EmptyStateView(
            title: "No Results Found",
            message: "Try different keywords",
            systemImage: "magnifyingglass"
        )
    }

    static func emptyBookmarks() -> EmptyStateView {
        EmptyStateView(
            title: "No Bookmarks",
            message: "Bookmark pages to quickly navigate to them later",
            systemImage: "bookmark"
        )
    }

    static func error(message: String, retryAction: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            title: "Something Went Wrong",
            message: message,
            systemImage: "exclamationmark.triangle",
            actionTitle: "Try Again",
            action: retryAction
        )
    }

    static func noConnection(retryAction: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            title: "No Internet Connection",
            message: "Please check your network settings and try again",
            systemImage: "wifi.slash",
            actionTitle: "Retry",
            action: retryAction
        )
    }
}

// MARK: - Loading State View
struct LoadingStateView: View {
    let message: String

    init(message: String = "Loading...") {
        self.message = message
    }

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(.circular)

            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Error State View
struct ErrorStateView: View {
    let title: String
    let message: String
    let retryAction: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundColor(.red)

            VStack(spacing: 8) {
                Text(title)
                    .font(.headline)

                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button("Retry", action: retryAction)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Preview
struct EmptyStateView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            EmptyStateView.emptyLibrary(action: {})
                .previewDisplayName("Empty Library")

            EmptyStateView.emptyNotes()
                .previewDisplayName("Empty Notes")

            EmptyStateView.emptySearch()
                .previewDisplayName("Empty Search")

            LoadingStateView()
                .previewDisplayName("Loading")

            ErrorStateView(
                title: "Error",
                message: "Something went wrong",
                retryAction: {}
            )
            .previewDisplayName("Error")
        }
    }
}
