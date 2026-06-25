import SwiftUI

// MARK: - Empty State View
struct EmptyStateView: View {
    let title: String
    let message: String
    let systemImage: String?
    let customImage: String? // Name of image in assets
    var actionTitle: String?
    var action: (() -> Void)?

    init(
        title: String,
        message: String,
        systemImage: String? = nil,
        customImage: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.customImage = customImage
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        VStack(spacing: 24) {
            if let customImage = customImage {
                Image(customImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 240, height: 240)
            } else if let systemImage = systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 60))
                    .foregroundColor(.followSecondaryText)
            }

            VStack(spacing: 8) {
                Text(title)
                    .font(.custom("Inter", size: 24).weight(.semibold))
                    .foregroundColor(.followInk)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.custom("Inter", size: 16))
                    .foregroundColor(.followSecondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.custom("Inter", size: 14).weight(.medium))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                }
                .buttonStyle(FollowButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.followBackground)
    }
}

// MARK: - Follow Button Style
struct FollowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.followAccent)
            .foregroundColor(.white)
            .cornerRadius(8)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}

// MARK: - Empty State Presets
extension EmptyStateView {
    static func emptyLibrary(action: @escaping () -> Void) -> EmptyStateView {
        EmptyStateView(
            title: "Your library is empty",
            message: "A minimalist space for your digital collection. Drag and drop books here to begin.",
            systemImage: "books.vertical", // Fallback if custom image not found
            customImage: "EmptyLibraryIllustration",
            actionTitle: "Import Books",
            action: action
        )
    }

    static func emptyNotes() -> EmptyStateView {
        EmptyStateView(
            title: "No notes yet",
            message: "Capture thoughts and highlights as you read. They will appear here for your review.",
            systemImage: "note.text",
            customImage: "EmptyNotesIllustration"
        )
    }
}
