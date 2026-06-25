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

// MARK: - Theme Colors (Readest/Follow Style)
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

    // Light Theme (Based on Design System)
    static let light = ThemeColors(
        background: Color(hex: "FFFFFF"),
        card: Color(hex: "F7F7F8"),
        primaryText: Color(hex: "1A1A1A"),
        secondaryText: Color(hex: "8A8A8A"),
        accent: Color(hex: "4C4C4C"),
        separator: Color(hex: "EEEEEE"),
        success: Color(hex: "07C160"),
        warning: Color(hex: "FF9500"),
        error: Color(hex: "BA1A1A")
    )

    // Dark Theme (Derived from Design System and Reader Dark Mode)
    static let dark = ThemeColors(
        background: Color(hex: "1A1A1A"),
        card: Color(hex: "2A2A2A"),
        primaryText: Color(hex: "E5E2E1"),
        secondaryText: Color(hex: "8A8A8A"),
        accent: Color(hex: "C8C6C6"),
        separator: Color(hex: "313030"),
        success: Color(hex: "07C160"),
        warning: Color(hex: "FF9500"),
        error: Color(hex: "FFDAD6")
    )
}

// MARK: - Reader Colors
struct ReaderColors {
    let background: Color
    let textColor: Color
    let tintColor: Color

    // Light Reader (Paper-like)
    static let lightReader = ReaderColors(
        background: Color(hex: "FFFFFF"),
        textColor: Color(hex: "1A1A1A"),
        tintColor: Color(hex: "4C4C4C")
    )

    // Dark Reader
    static let darkReader = ReaderColors(
        background: Color(hex: "1A1A1A"),
        textColor: Color(hex: "E5E2E1"),
        tintColor: Color(hex: "C8C6C6")
    )

    // Sepia Reader (Soft Warm)
    static let sepiaReader = ReaderColors(
        background: Color(hex: "F7F3F2"),
        textColor: Color(hex: "383435"),
        tintColor: Color(hex: "4C4C4C")
    )

    // Green Reader (Eye Protection - Keeping original or matching style)
    static let greenReader = ReaderColors(
        background: Color(hex: "CCE8CF"),
        textColor: Color(hex: "2D4A32"),
        tintColor: Color(hex: "2D4A32")
    )
}

// MARK: - Preset Background Colors
struct PresetBackgroundColors {
    static let backgrounds: [(name: String, color: Color)] = [
        ("White", Color(hex: "FFFFFF")),
        ("Off White", Color(hex: "F7F7F8")),
        ("Paper", Color(hex: "F7F3F2")),
        ("Sepia", Color(hex: "F5E6C8")),
        ("Green", Color(hex: "CCE8CF")),
        ("Dark", Color(hex: "1A1A1A")),
        ("Black", Color.black)
    ]

    static let textColors: [(name: String, color: Color)] = [
        ("Ink", Color(hex: "1A1A1A")),
        ("Charcoal", Color(hex: "4C4C4C")),
        ("Gray", Color(hex: "8A8A8A")),
        ("Paper Text", Color(hex: "E5E2E1")),
        ("White", Color.white)
    ]
}

// MARK: - Color Extensions
extension Color {
    // Design System Primary
    static let followAccent = Color(hex: "4C4C4C")

    // Design System Backgrounds
    static let followBackground = Color(hex: "FFFFFF")
    static let followSurface = Color(hex: "F7F7F8")

    static let followInk = Color(hex: "1A1A1A")
    static let followSecondaryText = Color(hex: "8A8A8A")

    // System Colors (macOS)
    static let systemBackground = Color(NSColor.windowBackgroundColor)
    static let secondarySystemBackground = Color(NSColor.controlBackgroundColor)
    static let tertiarySystemBackground = Color(NSColor.textBackgroundColor)

    // Label Colors
    static let label = Color(NSColor.labelColor)
    static let secondaryLabel = Color(NSColor.secondaryLabelColor)
    static let tertiaryLabel = Color(NSColor.tertiaryLabelColor)
    static let quaternaryLabel = Color(NSColor.quaternaryLabelColor)

    // Separator Colors
    static let separator = Color(hex: "EEEEEE")
}

// MARK: - Gradient Presets
struct GradientPresets {
    static let followAccent = LinearGradient(
        colors: [Color(hex: "4C4C4C"), Color(hex: "353535")],
        startPoint: .top,
        endPoint: .bottom
    )

    static let readingProgress = LinearGradient(
        colors: [Color(hex: "4C4C4C"), Color(hex: "1A1A1A")],
        startPoint: .leading,
        endPoint: .trailing
    )
}
