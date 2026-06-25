import SwiftUI

// MARK: - Theme
struct Theme {
    let colors: ThemeColors
    let readerColors: ReaderColors

    static let light = Theme(
        colors: .light,
        readerColors: .lightReader
    )

    static let dark = Theme(
        colors: .dark,
        readerColors: .darkReader
    )
}

// MARK: - Theme Colors (WeChat Style)
struct ThemeColors {
    let background: Color
    let card: Color
    let primaryText: Color
    let secondaryText: Color
    let accent: Color
    let separator: Color
    let success: Color
    let warning: Color
    let error: Color

    // Light Theme
    static let light = ThemeColors(
        background: Color(hex: "F7F7F7"),
        card: Color.white,
        primaryText: Color(hex: "191919"),
        secondaryText: Color(hex: "999999"),
        accent: Color(hex: "07C160"),
        separator: Color(hex: "E5E5E5"),
        success: Color(hex: "07C160"),
        warning: Color(hex: "FF9500"),
        error: Color(hex: "FF3B30")
    )

    // Dark Theme
    static let dark = ThemeColors(
        background: Color(hex: "111111"),
        card: Color(hex: "1E1E1E"),
        primaryText: Color(hex: "E5E5E5"),
        secondaryText: Color(hex: "888888"),
        accent: Color(hex: "07C160"),
        separator: Color(hex: "2A2A2A"),
        success: Color(hex: "07C160"),
        warning: Color(hex: "FF9500"),
        error: Color(hex: "FF453A")
    )
}

// MARK: - Reader Colors
struct ReaderColors {
    let background: Color
    let textColor: Color
    let tintColor: Color

    // Light Reader
    static let lightReader = ReaderColors(
        background: Color.white,
        textColor: Color(hex: "333333"),
        tintColor: Color(hex: "07C160")
    )

    // Dark Reader
    static let darkReader = ReaderColors(
        background: Color(hex: "1A1A1A"),
        textColor: Color(hex: "CCCCCC"),
        tintColor: Color(hex: "07C160")
    )

    // Sepia Reader
    static let sepiaReader = ReaderColors(
        background: Color(hex: "F5E6C8"),
        textColor: Color(hex: "5B4636"),
        tintColor: Color(hex: "8B4513")
    )

    // Green Reader (Eye Protection)
    static let greenReader = ReaderColors(
        background: Color(hex: "CCE8CF"),
        textColor: Color(hex: "2D4A32"),
        tintColor: Color(hex: "2D4A32")
    )
}

// MARK: - Preset Background Colors
struct PresetBackgroundColors {
    static let backgrounds: [(name: String, color: Color)] = [
        ("White", Color.white),
        ("Light Gray", Color(hex: "F5F5F5")),
        ("Sepia", Color(hex: "F5E6C8")),
        ("Green", Color(hex: "CCE8CF")),
        ("Light Blue", Color(hex: "E3F2FD")),
        ("Lavender", Color(hex: "F3E5F5")),
        ("Pink", Color(hex: "FCE4EC")),
        ("Dark Gray", Color(hex: "333333")),
        ("Black", Color.black)
    ]

    static let textColors: [(name: String, color: Color)] = [
        ("Black", Color.black),
        ("Dark Gray", Color(hex: "333333")),
        ("Gray", Color(hex: "666666")),
        ("Brown", Color(hex: "5B4636")),
        ("Dark Green", Color(hex: "2D4A32")),
        ("Navy", Color(hex: "1A237E")),
        ("White", Color.white),
        ("Light Gray", Color(hex: "CCCCCC"))
    ]
}

// MARK: - Color Extensions
extension Color {
    // WeChat Green
    static let wechatGreen = Color(hex: "07C160")

    // WeChat Background
    static let wechatBackground = Color(hex: "F7F7F7")
    static let wechatDarkBackground = Color(hex: "111111")

    // WeChat Card
    static let wechatCard = Color.white
    static let wechatDarkCard = Color(hex: "1E1E1E")

    // Reader Preset Colors
    static let readerBackground = Color.white
    static let readerDarkBackground = Color(hex: "1A1A1A")
    static let readerSepiaBackground = Color(hex: "F5E6C8")
    static let readerGreenBackground = Color(hex: "CCE8CF")

    // System Colors (macOS)
    static let systemBackground = Color(NSColor.windowBackgroundColor)
    static let secondarySystemBackground = Color(NSColor.controlBackgroundColor)
    static let tertiarySystemBackground = Color(NSColor.textBackgroundColor)

    // Label Colors
    static let label = Color(NSColor.labelColor)
    static let secondaryLabel = Color(NSColor.secondaryLabelColor)
    static let tertiaryLabel = Color(NSColor.tertiaryLabelColor)
    static let quaternaryLabel = Color(NSColor.quaternaryLabelColor)

    // Fill Colors
    static let systemFill = Color(NSColor.systemFill)
    static let secondarySystemFill = Color(NSColor.secondarySystemFill)
    static let tertiarySystemFill = Color(NSColor.tertiarySystemFill)
    static let quaternarySystemFill = Color(NSColor.quaternarySystemFill)

    // Separator Colors
    static let separator = Color(NSColor.separatorColor)
    static let opaqueSeparator = Color(NSColor.separatorColor)

    // Link Color
    static let link = Color(NSColor.linkColor)
}

// MARK: - Dynamic Color Provider
struct DynamicColor {
    let light: Color
    let dark: Color

    func color(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? dark : light
    }
}

// MARK: - Gradient Presets
struct GradientPresets {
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
