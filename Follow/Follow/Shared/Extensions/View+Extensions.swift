import SwiftUI

// MARK: - View Extensions
extension View {
    // MARK: - Conditional Modifier
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }

    // MARK: - Optional Modifier
    @ViewBuilder
    func ifLet<T, Content: View>(_ value: T?, transform: (Self, T) -> Content) -> some View {
        if let value = value {
            transform(self, value)
        } else {
            self
        }
    }

    // MARK: - Corner Radius
    func cornerRadius(_ radius: CGFloat, corners: NSRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }

    // MARK: - Card Style
    func cardStyle(
        backgroundColor: Color = Color(NSColor.windowBackgroundColor),
        cornerRadius: CGFloat = 8,
        shadowRadius: CGFloat = 0
    ) -> some View {
        self
            .background(backgroundColor)
            .cornerRadius(cornerRadius)
            .if(shadowRadius > 0) {
                -bash.shadow(color: .black.opacity(0.05), radius: shadowRadius, y: 2)
            }
    }

    // MARK: - Follow Style Card (Based on Stitch Design)
    func followCardStyle() -> some View {
        self
            .background(Color.followSurface)
            .cornerRadius(8)
            // Design System says: Use shadows sparingly. Only for floating modals or popovers.
    }

    // MARK: - Keyboard Shortcuts
    func onKeyDown(
        key: KeyEquivalent,
        modifiers: EventModifiers = [],
        perform action: @escaping () -> Void
    ) -> some View {
        self.background(
            KeyboardShortcutHandler(key: key, modifiers: modifiers, action: action)
        )
    }
}

// MARK: - Rounded Corner Shape
struct RoundedCorner: Shape {
    var radius: CGFloat
    var corners: NSRectCorner

    func path(in rect: CGRect) -> Path {
        let path = NSBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// MARK: - NSBezierPath Extension
extension NSBezierPath {
    var cgPath: CGPath {
        let path = CGMutablePath()
        var points = [CGPoint](repeating: .zero, count: 3)

        for i in 0..<elementCount {
            let type = element(at: i, associatedPoints: &points)
            switch type {
            case .moveTo:
                path.move(to: points[0])
            case .lineTo:
                path.addLine(to: points[0])
            case .curveTo:
                path.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .closePath:
                path.closeSubpath()
            @unknown default:
                break
            }
        }

        return path
    }
}

// MARK: - NSRectCorner
struct NSRectCorner: OptionSet {
    let rawValue: Int

    static let topLeft = NSRectCorner(rawValue: 1 << 0)
    static let topRight = NSRectCorner(rawValue: 1 << 1)
    static let bottomLeft = NSRectCorner(rawValue: 1 << 2)
    static let bottomRight = NSRectCorner(rawValue: 1 << 3)
    static let allCorners: NSRectCorner = [.topLeft, .topRight, .bottomLeft, .bottomRight]
}

// MARK: - Keyboard Shortcut Handler
struct KeyboardShortcutHandler: NSViewRepresentable {
    let key: KeyEquivalent
    let modifiers: EventModifiers
    let action: () -> Void

    func makeNSView(context: Context) -> NSView {
        let view = NSEventView()
        view.keyHandler = action
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

class NSEventView: NSView {
    var keyHandler: (() -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        keyHandler?()
    }
}

// MARK: - Animation Extensions
extension Animation {
    static let springResponse = Animation.spring(response: 0.3, dampingFraction: 0.7)
    static let smooth = Animation.easeInOut(duration: 0.3)
    static let bouncy = Animation.spring(response: 0.4, dampingFraction: 0.6)
}

// MARK: - String Extensions
extension String {
    var localized: String {
        NSLocalizedString(self, comment: "")
    }

    func localized(_ arguments: CVarArg...) -> String {
        String(format: NSLocalizedString(self, comment: ""), arguments: arguments)
    }
}

// MARK: - Date Extensions
extension Date {
    var relativeDescription: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: self, relativeTo: Date())
    }

    var shortDescription: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: self)
    }
}

// MARK: - Double Extensions
extension Double {
    var percentageString: String {
        "\(Int(self * 100))%"
    }

    var formatted: String {
        String(format: "%.1f", self)
    }
}
