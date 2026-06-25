import SwiftUI

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: SettingsTab = .reading

    var body: some View {
        TabView(selection: $selectedTab) {
            ReadingSettingsView()
                .tabItem {
                    Label("Reading", systemImage: "book")
                }
                .tag(SettingsTab.reading)

            SyncSettingsView()
                .tabItem {
                    Label("iCloud", systemImage: "icloud")
                }
                .tag(SettingsTab.sync)

            AboutView()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
                .tag(SettingsTab.about)
        }
        .frame(width: 500, height: 400)
    }
}

// MARK: - Settings Tab
enum SettingsTab: String, CaseIterable {
    case reading = "reading"
    case sync = "sync"
    case about = "about"
}

// MARK: - Reading Settings View
struct ReadingSettingsView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var fontManager = FontManager.shared
    @StateObject private var themeManager = ThemeManager.shared

    var body: some View {
        Form {
            // Theme
            Section("Appearance") {
                Picker("Theme", selection: Binding(
                    get: { themeManager.isDarkMode ? "dark" : "light" },
                    set: { themeManager.setThemeMode($0 == "dark" ? .dark : .light) }
                )) {
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
            }

            // Font Settings
            Section("Font") {
                Picker("Font Family", selection: $fontManager.currentFont) {
                    ForEach(fontManager.availableFonts, id: \.name) { font in
                        Text(font.displayName).tag(font.name)
                    }
                }

                HStack {
                    Text("Size")
                    Slider(value: $fontManager.fontSize, in: fontManager.minFontSize...fontManager.maxFontSize, step: 1)
                    Text("\(Int(fontManager.fontSize))pt")
                        .monospacedDigit()
                        .frame(width: 40)
                }

                HStack {
                    Text("Line Spacing")
                    Slider(value: $fontManager.lineSpacing, in: fontManager.minLineSpacing...fontManager.maxLineSpacing, step: 0.1)
                    Text(String(format: "%.1fx", fontManager.lineSpacing))
                        .monospacedDigit()
                        .frame(width: 40)
                }

                HStack {
                    Text("Paragraph Spacing")
                    Slider(value: $fontManager.paragraphSpacing, in: fontManager.minParagraphSpacing...fontManager.maxParagraphSpacing, step: 2)
                    Text("\(Int(fontManager.paragraphSpacing))pt")
                        .monospacedDigit()
                        .frame(width: 40)
                }
            }

            // Presets
            Section("Presets") {
                ForEach(FontPreset.presets) { preset in
                    Button(action: { preset.apply(to: fontManager) }) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(preset.name)
                                    .font(.body)
                                Text("\(preset.fontFamily) • \(Int(preset.fontSize))pt")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            if fontManager.currentFont == preset.fontFamily &&
                               fontManager.fontSize == preset.fontSize {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            // Reset
            Section {
                Button("Reset to Defaults") {
                    fontManager.resetToDefaults()
                }
                .foregroundColor(.red)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Sync Settings View
struct SyncSettingsView: View {
    @StateObject private var syncManager = CloudKitSyncManager.shared

    var body: some View {
        Form {
            // iCloud Status
            Section("iCloud Status") {
                HStack {
                    Image(systemName: syncManager.syncStatus.icon)
                        .foregroundColor(syncManager.syncStatus.color)
                    Text(syncStatusText)
                    Spacer()
                    if syncManager.syncStatus == .syncing {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(0.8)
                    }
                }

                if let lastSync = syncManager.lastSyncDate {
                    HStack {
                        Text("Last Synced")
                        Spacer()
                        Text(lastSync, style: .relative)
                            .foregroundColor(.secondary)
                    }
                }

                if let error = syncManager.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }

            // Sync Options
            Section("Sync Options") {
                Toggle("Reading Progress", isOn: $syncManager.isSyncProgressEnabled)
                Toggle("Notes & Highlights", isOn: $syncManager.isSyncNotesEnabled)
                Toggle("Reader Settings", isOn: $syncManager.isSyncSettingsEnabled)

                Toggle(isOn: $syncManager.isSyncBooksEnabled) {
                    HStack {
                        Text("Book Files")
                        Spacer()
                        if syncManager.isSyncBooksEnabled {
                            Text(syncManager.calculateSyncSize())
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                if syncManager.isSyncBooksEnabled {
                    Text("Book files are limited to 100MB each")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Actions
            Section {
                Button("Sync Now") {
                    syncManager.performSync()
                }
                .disabled(syncManager.syncStatus == .syncing)

                Button("Delete iCloud Data") {
                    // Show confirmation
                }
                .foregroundColor(.red)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private var syncStatusText: String {
        switch syncManager.syncStatus {
        case .idle:
            return "Ready"
        case .syncing:
            return "Syncing..."
        case .completed:
            return "Up to Date"
        case .error(let message):
            return message
        }
    }
}

// MARK: - About View
struct AboutView: View {
    var body: some View {
        VStack(spacing: 24) {
            // App Icon
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 80, height: 80)
                .cornerRadius(16)

            VStack(spacing: 8) {
                Text("FollowReader")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Version \(appVersion)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Divider()

            VStack(spacing: 12) {
                Text("A beautiful reading app for macOS")
                    .font(.body)
                    .multilineTextAlignment(.center)

                Text("Supports EPUB, PDF, and TXT formats")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Divider()

            VStack(spacing: 8) {
                Link("Privacy Policy", destination: URL(string: "https://example.com/privacy")!)
                Link("Terms of Service", destination: URL(string: "https://example.com/terms")!)
                Link("Contact Support", destination: URL(string: "mailto:support@example.com")!)
            }
            .font(.caption)

            Spacer()

            Text("© 2024 FollowReader. All rights reserved.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}

// MARK: - Settings Preview
struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .environmentObject(AppState())
    }
}
