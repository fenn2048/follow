import SwiftUI
import Combine

// MARK: - App State
@MainActor
class AppState: ObservableObject {
    // MARK: - Published Properties
    @Published var selectedBook: Book?
    @Published var showImportDialog = false
    @Published var isSidebarVisible = true
    @Published var isDarkMode = false
    @Published var syncStatus: SyncStatus = .idle

    // MARK: - Theme
    @Published var currentTheme: Theme = .light

    // MARK: - Reader Settings
    @Published var fontSize: Double = 16
    @Published var fontFamily: String = "System"
    @Published var lineSpacing: Double = 1.5
    @Published var paragraphSpacing: Double = 8
    @Published var backgroundColor: Color = .white
    @Published var textColor: Color = .black
    @Published var brightness: Double = 1.0

    // MARK: - Sync Settings
    @Published var syncBooksEnabled = false
    @Published var syncProgressEnabled = true
    @Published var syncNotesEnabled = true
    @Published var syncSettingsEnabled = true

    // MARK: - Private
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults = UserDefaults.standard

    // MARK: - Initialization
    init() {
        loadSettings()
        setupThemeObserver()
    }

    // MARK: - Theme Setup
    func setupTheme() {
        let appearance = NSApp.effectiveAppearance
        isDarkMode = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        currentTheme = isDarkMode ? .dark : .light
    }

    private func setupThemeObserver() {
        DistributedNotificationCenter.default().publisher(for: NSNotification.Name("AppleInterfaceThemeChangedNotification"))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.setupTheme()
            }
            .store(in: &cancellables)
    }

    // MARK: - Theme Toggle
    func toggleTheme() {
        isDarkMode.toggle()
        currentTheme = isDarkMode ? .dark : .light
        saveSettings()
    }

    // MARK: - Sidebar Toggle
    func toggleSidebar() {
        withAnimation(.easeInOut(duration: 0.3)) {
            isSidebarVisible.toggle()
        }
    }

    // MARK: - App Lifecycle
    func handleAppBecameActive() {
        // Refresh sync status
        CloudKitSyncManager.shared.checkSyncStatus()
    }

    func handleAppBecameInactive() {
        // Save current reading progress
        if let book = selectedBook {
            saveReadingProgress(for: book)
        }
    }

    func handleAppEnteredBackground() {
        // Save all pending changes
        PersistenceController.shared.save()
    }

    // MARK: - Reading Progress
    func saveReadingProgress(for book: Book) {
        guard let progress = book.progress else { return }
        progress.updatedAt = Date()
        PersistenceController.shared.save()
    }

    // MARK: - Settings Persistence
    private func loadSettings() {
        fontSize = userDefaults.double(forKey: "fontSize") == 0 ? 16 : userDefaults.double(forKey: "fontSize")
        fontFamily = userDefaults.string(forKey: "fontFamily") ?? "System"
        lineSpacing = userDefaults.double(forKey: "lineSpacing") == 0 ? 1.5 : userDefaults.double(forKey: "lineSpacing")
        paragraphSpacing = userDefaults.double(forKey: "paragraphSpacing") == 0 ? 8 : userDefaults.double(forKey: "paragraphSpacing")
        brightness = userDefaults.double(forKey: "brightness") == 0 ? 1.0 : userDefaults.double(forKey: "brightness")

        syncBooksEnabled = userDefaults.bool(forKey: "syncBooksEnabled")
        syncProgressEnabled = userDefaults.bool(forKey: "syncProgressEnabled")
        syncNotesEnabled = userDefaults.bool(forKey: "syncNotesEnabled")
        syncSettingsEnabled = userDefaults.bool(forKey: "syncSettingsEnabled")

        isDarkMode = userDefaults.bool(forKey: "isDarkMode")
        currentTheme = isDarkMode ? .dark : .light
    }

    private func saveSettings() {
        userDefaults.set(fontSize, forKey: "fontSize")
        userDefaults.set(fontFamily, forKey: "fontFamily")
        userDefaults.set(lineSpacing, forKey: "lineSpacing")
        userDefaults.set(paragraphSpacing, forKey: "paragraphSpacing")
        userDefaults.set(brightness, forKey: "brightness")
        userDefaults.set(isDarkMode, forKey: "isDarkMode")

        userDefaults.set(syncBooksEnabled, forKey: "syncBooksEnabled")
        userDefaults.set(syncProgressEnabled, forKey: "syncProgressEnabled")
        userDefaults.set(syncNotesEnabled, forKey: "syncNotesEnabled")
        userDefaults.set(syncSettingsEnabled, forKey: "syncSettingsEnabled")
    }

    // MARK: - Import
    func importBooks(from urls: [URL]) {
        ImportManager.shared.importBooks(from: urls)
    }
}

// MARK: - Sync Status
enum SyncStatus: Equatable {
    case idle
    case syncing
    case completed
    case error(String)

    var icon: String {
        switch self {
        case .idle: return "icloud"
        case .syncing: return "arrow.triangle.2.circlepath.icloud"
        case .completed: return "checkmark.icloud"
        case .error: return "exclamationmark.icloud"
        }
    }

    var color: Color {
        switch self {
        case .idle: return .secondary
        case .syncing: return .blue
        case .completed: return .green
        case .error: return .red
        }
    }
}
