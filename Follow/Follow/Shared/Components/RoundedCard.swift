import SwiftUI

// MARK: - Rounded Card
struct RoundedCard<Content: View>: View {
    let content: Content
    var backgroundColor: Color = .followSurface
    var cornerRadius: CGFloat = 8
    var padding: CGFloat = 16
    var shadowRadius: CGFloat = 0

    init(
        backgroundColor: Color = .followSurface,
        cornerRadius: CGFloat = 8,
        padding: CGFloat = 16,
        shadowRadius: CGFloat = 0,
        @ViewBuilder content: () -> Content
    ) {
        self.backgroundColor = backgroundColor
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.shadowRadius = shadowRadius
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(backgroundColor)
            .cornerRadius(cornerRadius)
            .if(shadowRadius > 0) {
                -bash.shadow(color: .black.opacity(0.05), radius: shadowRadius, y: 2)
            }
    }
}

// MARK: - Card View Modifiers
extension View {
    func roundedCard(
        backgroundColor: Color = .followSurface,
        cornerRadius: CGFloat = 8,
        padding: CGFloat = 16,
        shadowRadius: CGFloat = 0
    ) -> some View {
        RoundedCard(
            backgroundColor: backgroundColor,
            cornerRadius: cornerRadius,
            padding: padding,
            shadowRadius: shadowRadius
        ) {
            self
        }
    }
}
