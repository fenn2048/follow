import SwiftUI

// MARK: - Font Manager
@MainActor
class FontManager: ObservableObject {
    static let shared = FontManager()

    // MARK: - Published Properties
    @Published var currentFont: String = "Inter"
    @Published var fontSize: Double = 16
    @Published var lineSpacing: Double = 1.5
    @Published var paragraphSpacing: Double = 16

    // MARK: - Private Properties
    private let userDefaults = UserDefaults.standard

    // MARK: - Available Fonts
    let availableFonts: [(name: String, displayName: String)] = [
        ("Inter", "Inter (Default)"),
        ("System", "System Default"),
        ("Georgia", "Georgia"),
        ("Palatino", "Palatino"),
        ("Baskerville", "Baskerville"),
        ("Helvetica Neue", "Helvetica Neue"),
        ("PingFang SC", "PingFang SC"),
        ("STSong", "STSong")
    ]

    // MARK: - Initialization
    init() {
        loadSettings()
    }

    // MARK: - Load Settings
    private func loadSettings() {
        currentFont = userDefaults.string(forKey: "fontFamily") ?? "Inter"
        fontSize = userDefaults.double(forKey: "fontSize") == 0 ? 16 : userDefaults.double(forKey: "fontSize")
        lineSpacing = userDefaults.double(forKey: "lineSpacing") == 0 ? 1.5 : userDefaults.double(forKey: "lineSpacing")
        paragraphSpacing = userDefaults.double(forKey: "paragraphSpacing") == 0 ? 16 : userDefaults.double(forKey: "paragraphSpacing")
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

    // MARK: - Design System Styles
    func headlineLarge() -> Font {
        .custom("Inter", size: 32).weight(.semibold)
    }

    func headlineMedium() -> Font {
        .custom("Inter", size: 24).weight(.semibold)
    }

    func bodyLarge() -> Font {
        .custom("Inter", size: 16)
    }

    func bodyMedium() -> Font {
        .custom("Inter", size: 14)
    }

    func labelMedium() -> Font {
        .custom("Inter", size: 12).weight(.medium)
    }

    // MARK: - Font Size Range
    let minFontSize: Double = 12
    let maxFontSize: Double = 32

    // MARK: - Line Spacing Range
    let minLineSpacing: Double = 1.0
    let maxLineSpacing: Double = 3.0

    // MARK: - Paragraph Spacing Range
    let minParagraphSpacing: Double = 0
    let maxParagraphSpacing: Double = 32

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
        currentFont = "Inter"
        fontSize = 16
        lineSpacing = 1.5
        paragraphSpacing = 16
        saveSettings()
    }
}
