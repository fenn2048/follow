import SwiftUI
import Combine

// MARK: - Theme Manager
@MainActor
class ThemeManager: ObservableObject {
    static let shared = ThemeManager()

    // MARK: - Published Properties
    @Published var currentTheme: Theme = .light
    @Published var isDarkMode: Bool = false

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults = UserDefaults.standard

    // MARK: - Initialization
    init() {
        loadThemePreference()
        setupSystemThemeObserver()
    }

    // MARK: - Theme Setup
    private func loadThemePreference() {
        let savedTheme = userDefaults.string(forKey: "themeMode") ?? "system"

        switch savedTheme {
        case "light":
            isDarkMode = false
            currentTheme = .light
        case "dark":
            isDarkMode = true
            currentTheme = .dark
        default: // system
            updateFromSystemTheme()
        }
    }

    private func setupSystemThemeObserver() {
        DistributedNotificationCenter.default().publisher(for: NSNotification.Name("AppleInterfaceThemeChangedNotification"))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                let savedTheme = self?.userDefaults.string(forKey: "themeMode") ?? "system"
                if savedTheme == "system" {
                    self?.updateFromSystemTheme()
                }
            }
            .store(in: &cancellables)
    }

    private func updateFromSystemTheme() {
        let appearance = NSApp.effectiveAppearance
        isDarkMode = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        currentTheme = isDarkMode ? .dark : .light
    }

    // MARK: - Theme Toggle
    func toggleTheme() {
        isDarkMode.toggle()
        currentTheme = isDarkMode ? .dark : .light
        userDefaults.set(isDarkMode ? "dark" : "light", forKey: "themeMode")
    }

    func setThemeMode(_ mode: ThemeMode) {
        switch mode {
        case .light:
            isDarkMode = false
            currentTheme = .light
        case .dark:
            isDarkMode = true
            currentTheme = .dark
        case .system:
            updateFromSystemTheme()
        }
        userDefaults.set(mode.rawValue, forKey: "themeMode")
    }

    // MARK: - Color Getters
    var backgroundColor: Color {
        currentTheme.colors.background
    }

    var cardBackgroundColor: Color {
        currentTheme.colors.card
    }

    var primaryTextColor: Color {
        currentTheme.colors.primaryText
    }

    var secondaryTextColor: Color {
        currentTheme.colors.secondaryText
    }

    var accentColor: Color {
        currentTheme.colors.accent
    }

    var separatorColor: Color {
        currentTheme.colors.separator
    }

    var readerBackgroundColor: Color {
        currentTheme.readerColors.background
    }

    var readerTextColor: Color {
        currentTheme.readerColors.textColor
    }
}

// MARK: - Theme Mode
enum ThemeMode: String, CaseIterable, Identifiable {
    case light = "light"
    case dark = "dark"
    case system = "system"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .system: return "System"
        }
    }

    var icon: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }
}
