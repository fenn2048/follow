import SwiftUI

// MARK: - Color Extensions
extension Color {
    // MARK: - Hex Initialization
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    // MARK: - Hex String
    var hexString: String {
        guard let components = NSColor(self).usingColorSpace(.sRGB)?.components else {
            return "000000"
        }

        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)

        return String(format: "%02X%02X%02X", r, g, b)
    }

    // MARK: - WeChat Colors
    static let wechatGreen = Color(hex: "07C160")
    static let wechatBackground = Color(hex: "F7F7F7")
    static let wechatDarkBackground = Color(hex: "111111")
    static let wechatCard = Color.white
    static let wechatDarkCard = Color(hex: "1E1E1E")

    // MARK: - System Colors
    static let systemBackground = Color(NSColor.windowBackgroundColor)
    static let secondarySystemBackground = Color(NSColor.controlBackgroundColor)
    static let tertiarySystemBackground = Color(NSColor.textBackgroundColor)

    // MARK: - Label Colors
    static let label = Color(NSColor.labelColor)
    static let secondaryLabel = Color(NSColor.secondaryLabelColor)
    static let tertiaryLabel = Color(NSColor.tertiaryLabelColor)
    static let quaternaryLabel = Color(NSColor.quaternaryLabelColor)

    // MARK: - Fill Colors
    static let systemFill = Color(NSColor.systemFill)
    static let secondarySystemFill = Color(NSColor.secondarySystemFill)
    static let tertiarySystemFill = Color(NSColor.tertiarySystemFill)
    static let quaternarySystemFill = Color(NSColor.quaternarySystemFill)

    // MARK: - Separator Colors
    static let separator = Color(NSColor.separatorColor)
    static let opaqueSeparator = Color(NSColor.separatorColor)

    // MARK: - Link Color
    static let link = Color(NSColor.linkColor)

    // MARK: - Dynamic Colors
    static func dynamicColor(light: Color, dark: Color) -> Color {
        Color(NSColor(name: nil) { appearance in
            if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
                return NSColor(dark)
            } else {
                return NSColor(light)
            }
        })
    }

    // MARK: - Reader Preset Colors
    static let readerBackground = Color.white
    static let readerDarkBackground = Color(hex: "1A1A1A")
    static let readerSepiaBackground = Color(hex: "F5E6C8")
    static let readerGreenBackground = Color(hex: "CCE8CF")

    // MARK: - Highlight Colors
    static let highlightYellow = Color(hex: "FFEB3B").opacity(0.4)
    static let highlightGreen = Color(hex: "4CAF50").opacity(0.4)
    static let highlightBlue = Color(hex: "2196F3").opacity(0.4)
    static let highlightPink = Color(hex: "E91E63").opacity(0.4)
    static let highlightPurple = Color(hex: "9C27B0").opacity(0.4)
}

// MARK: - Gradient Presets
extension LinearGradient {
    static let wechatGreen = LinearGradient(
        colors: [Color(hex: "07C160"), Color(hex: "06AD56")],
        startPoint: .top,
        endPoint: .bottom
    )

    static let readingProgress = LinearGradient(
        colors: [Color(hex: "07C160"), Color(hex: "05A34E")],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let sunset = LinearGradient(
        colors: [Color(hex: "FF6B6B"), Color(hex: "FFE66D")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let ocean = LinearGradient(
        colors: [Color(hex: "667EEA"), Color(hex: "764BA2")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - NSColor Extensions
extension NSColor {
    var swiftUIColor: Color {
        Color(self)
    }

    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            srgbRed: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }
}
