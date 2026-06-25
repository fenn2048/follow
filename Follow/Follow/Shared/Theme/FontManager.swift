import SwiftUI

// MARK: - Font Manager
@MainActor
class FontManager: ObservableObject {
    static let shared = FontManager()

    // MARK: - Published Properties
    @Published var currentFont: String = "System"
    @Published var fontSize: Double = 16
    @Published var lineSpacing: Double = 1.5
    @Published var paragraphSpacing: Double = 8

    // MARK: - Private Properties
    private let userDefaults = UserDefaults.standard

    // MARK: - Available Fonts
    let availableFonts: [(name: String, displayName: String)] = [
        ("System", "System Default"),
        ("Georgia", "Georgia"),
        ("Times New Roman", "Times New Roman"),
        ("Palatino", "Palatino"),
        ("Baskerville", "Baskerville"),
        ("Garamond", "Garamond"),
        ("Helvetica Neue", "Helvetica Neue"),
        ("Avenir", "Avenir"),
        ("Futura", "Futura"),
        ("Menlo", "Menlo"),
        ("SF Mono", "SF Mono"),
        ("PingFang SC", "PingFang SC (Chinese)"),
        ("Hiragino Sans", "Hiragino Sans (Chinese)"),
        ("STSong", "STSong (Chinese)")
    ]

    // MARK: - Initialization
    init() {
        loadSettings()
    }

    // MARK: - Load Settings
    private func loadSettings() {
        currentFont = userDefaults.string(forKey: "fontFamily") ?? "System"
        fontSize = userDefaults.double(forKey: "fontSize") == 0 ? 16 : userDefaults.double(forKey: "fontSize")
        lineSpacing = userDefaults.double(forKey: "lineSpacing") == 0 ? 1.5 : userDefaults.double(forKey: "lineSpacing")
        paragraphSpacing = userDefaults.double(forKey: "paragraphSpacing") == 0 ? 8 : userDefaults.double(forKey: "paragraphSpacing")
    }

    // MARK: - Save Settings
    func saveSettings() {
        userDefaults.set(currentFont, forKey: "fontFamily")
        userDefaults.set(fontSize, forKey: "fontSize")
        userDefaults.set(lineSpacing, forKey: "lineSpacing")
        userDefaults.set(paragraphSpacing, forKey: "paragraphSpacing")
    }

    // MARK: - Font Getters
    var nsFont: NSFont {
        if currentFont == "System" {
            return NSFont.systemFont(ofSize: fontSize)
        }
        return NSFont(name: currentFont, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
    }

    var swiftUIFont: Font {
        if currentFont == "System" {
            return .system(size: fontSize)
        }
        return .custom(currentFont, size: fontSize)
    }

    // MARK: - Font Size Range
    let minFontSize: Double = 12
    let maxFontSize: Double = 32

    // MARK: - Line Spacing Range
    let minLineSpacing: Double = 1.0
    let maxLineSpacing: Double = 3.0

    // MARK: - Paragraph Spacing Range
    let minParagraphSpacing: Double = 0
    let maxParagraphSpacing: Double = 24

    // MARK: - Increase/Decrease Font Size
    func increaseFontSize() {
        fontSize = min(fontSize + 2, maxFontSize)
        saveSettings()
    }

    func decreaseFontSize() {
        fontSize = max(fontSize - 2, minFontSize)
        saveSettings()
    }

    // MARK: - Reset to Defaults
    func resetToDefaults() {
        currentFont = "System"
        fontSize = 16
        lineSpacing = 1.5
        paragraphSpacing = 8
        saveSettings()
    }

    // MARK: - Text Attributes
    var textAttributes: [NSAttributedString.Key: Any] {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing * fontSize - fontSize
        paragraphStyle.paragraphSpacing = paragraphSpacing
        paragraphStyle.alignment = .left

        return [
            .font: nsFont,
            .paragraphStyle: paragraphStyle,
            .foregroundColor: NSColor.labelColor
        ]
    }

    var attributedStringConfiguration: AttributedString.Configuration {
        // SwiftUI AttributedString configuration
        return .init()
    }
}

// MARK: - Font Preset
struct FontPreset: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let fontFamily: String
    let fontSize: Double
    let lineSpacing: Double
    let paragraphSpacing: Double

    static let presets: [FontPreset] = [
        FontPreset(
            name: "Default",
            fontFamily: "System",
            fontSize: 16,
            lineSpacing: 1.5,
            paragraphSpacing: 8
        ),
        FontPreset(
            name: "Compact",
            fontFamily: "Helvetica Neue",
            fontSize: 14,
            lineSpacing: 1.3,
            paragraphSpacing: 6
        ),
        FontPreset(
            name: "Comfortable",
            fontFamily: "Georgia",
            fontSize: 18,
            lineSpacing: 1.8,
            paragraphSpacing: 12
        ),
        FontPreset(
            name: "Large Print",
            fontFamily: "System",
            fontSize: 24,
            lineSpacing: 2.0,
            paragraphSpacing: 16
        ),
        FontPreset(
            name: "Novel",
            fontFamily: "Palatino",
            fontSize: 16,
            lineSpacing: 1.6,
            paragraphSpacing: 10
        ),
        FontPreset(
            name: "Technical",
            fontFamily: "Menlo",
            fontSize: 14,
            lineSpacing: 1.4,
            paragraphSpacing: 8
        )
    ]

    func apply(to fontManager: FontManager) {
        fontManager.currentFont = fontFamily
        fontManager.fontSize = fontSize
        fontManager.lineSpacing = lineSpacing
        fontManager.paragraphSpacing = paragraphSpacing
        fontManager.saveSettings()
    }
}

// MARK: - Text Layout Helper
struct TextLayoutHelper {
    static func calculatePages(
        text: String,
        font: NSFont,
        lineSpacing: CGFloat,
        pageSize: CGSize
    ) -> Int {
        let textStorage = NSTextStorage(string: text)
        let textContainer = NSTextContainer(size: pageSize)
        let layoutManager = NSLayoutManager()

        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        textStorage.addAttribute(.font, value: font, range: NSRange(location: 0, length: text.length))

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing
        textStorage.addAttribute(.paragraphStyle, value: paragraphStyle, range: NSRange(location: 0, length: text.length))

        // Force layout
        layoutManager.ensureLayout(for: textContainer)

        let numberOfGlyphs = layoutManager.numberOfGlyphs
        var pageCount = 0
        var glyphIndex = 0

        while glyphIndex < numberOfGlyphs {
            var glyphRange = NSRange()
            layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &glyphRange)
            glyphIndex = NSMaxRange(glyphRange)
            pageCount += 1
        }

        return max(1, pageCount)
    }

    static func characterOffset(
        for page: Int,
        text: String,
        font: NSFont,
        lineSpacing: CGFloat,
        pageSize: CGSize
    ) -> Int {
        let textStorage = NSTextStorage(string: text)
        let textContainer = NSTextContainer(size: pageSize)
        let layoutManager = NSLayoutManager()

        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)

        textStorage.addAttribute(.font, value: font, range: NSRange(location: 0, length: text.length))

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = lineSpacing
        textStorage.addAttribute(.paragraphStyle, value: paragraphStyle, range: NSRange(location: 0, length: text.length))

        layoutManager.ensureLayout(for: textContainer)

        let numberOfGlyphs = layoutManager.numberOfGlyphs
        var currentPage = 0
        var glyphIndex = 0

        while glyphIndex < numberOfGlyphs && currentPage < page {
            var glyphRange = NSRange()
            layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: &glyphRange)
            glyphIndex = NSMaxRange(glyphRange)
            currentPage += 1
        }

        return glyphIndex
    }
}
