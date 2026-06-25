import SwiftUI

// MARK: - Settings View
struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: SettingsTab = .appearance

    var body: some View {
        HStack(spacing: 0) {
            // Sidebar Navigation
            VStack(alignment: .leading, spacing: 4) {
                ForEach(SettingsTab.allCases) { tab in
                    SettingsNavButton(
                        tab: tab,
                        isSelected: selectedTab == tab,
                        action: { selectedTab = tab }
                    )
                }
                Spacer()
            }
            .padding(.vertical, 24)
            .padding(.horizontal, 12)
            .frame(width: 200)
            .background(Color.followSurface)

            Divider()

            // Content Area
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    Text(selectedTab.displayName)
                        .font(.custom("Inter", size: 24).weight(.bold))
                        .foregroundColor(.followInk)
                        .padding(.bottom, 8)

                    switch selectedTab {
                    case .appearance:
                        AppearanceSettingsView()
                    case .icloud:
                        ICloudSettingsView()
                    case .about:
                        AboutSettingsView()
                    }
                }
                .padding(40)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.followBackground)
        }
        .frame(width: 800, height: 600)
    }
}

// MARK: - Settings Tabs
enum SettingsTab: String, CaseIterable, Identifiable {
    case appearance, icloud, about

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .appearance: return "Appearance"
        case .icloud: return "iCloud Sync"
        case .about: return "About"
        }
    }

    var icon: String {
        switch self {
        case .appearance: return "paintbrush"
        case .icloud: return "icloud"
        case .about: return "info.circle"
        }
    }
}

// MARK: - Nav Button
struct SettingsNavButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: tab.icon)
                    .frame(width: 20)
                Text(tab.displayName)
                    .font(.custom("Inter", size: 14).weight(isSelected ? .semibold : .regular))
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? Color.followAccent.opacity(0.1) : Color.clear)
            .foregroundColor(isSelected ? Color.followAccent : Color.followSecondaryText)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Appearance Settings
struct AppearanceSettingsView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var fontManager = FontManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            SettingsSection(title: "INTERFACE") {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("Dark Mode")
                        Spacer()
                        Toggle("", isOn: $appState.isDarkMode)
                            .toggleStyle(.switch)
                    }

                    HStack {
                        Text("System Appearance")
                        Spacer()
                        Button("Match System") {
                            appState.setupTheme()
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }

            SettingsSection(title: "DEFAULT TYPOGRAPHY") {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Font Family")
                            .font(.caption)
                            .foregroundColor(.followSecondaryText)
                        Picker("", selection: $appState.fontFamily) {
                            ForEach(fontManager.availableFonts, id: \.name) { font in
                                Text(font.displayName).tag(font.name)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Default Font Size")
                            .font(.caption)
                            .foregroundColor(.followSecondaryText)
                        HStack {
                            Slider(value: $appState.fontSize, in: 12...32, step: 1)
                            Text("\(Int(appState.fontSize))pt")
                                .frame(width: 40)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - iCloud Settings
struct ICloudSettingsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            SettingsSection(title: "SYNC PREFERENCES") {
                VStack(alignment: .leading, spacing: 16) {
                    SyncToggleRow(title: "Sync Books", isOn: $appState.syncBooksEnabled, description: "Upload book files to iCloud (Max 100MB per file)")
                    SyncToggleRow(title: "Reading Progress", isOn: $appState.syncProgressEnabled, description: "Keep your place across all devices")
                    SyncToggleRow(title: "Notes & Highlights", isOn: $appState.syncNotesEnabled, description: "Sync your annotations")
                    SyncToggleRow(title: "App Settings", isOn: $appState.syncSettingsEnabled, description: "Sync your appearance preferences")
                }
            }

            CloudKitStatusBadge()
                .padding(.top, 8)
        }
    }
}

struct SyncToggleRow: View {
    let title: String
    @Binding var isOn: Bool
    let description: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.custom("Inter", size: 14).weight(.medium))
                Spacer()
                Toggle("", isOn: $isOn)
                    .toggleStyle(.switch)
            }
            Text(description)
                .font(.custom("Inter", size: 12))
                .foregroundColor(.followSecondaryText)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - About Settings
struct AboutSettingsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 20) {
                Image(systemName: "book.closed.fill")
                    .resizable()
                    .frame(width: 64, height: 64)
                    .foregroundColor(.followAccent)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Follow")
                        .font(.custom("Inter", size: 24).weight(.bold))
                    Text("Version 1.0.0")
                        .foregroundColor(.followSecondaryText)
                }
            }
            .padding(.vertical, 12)

            Text("Follow is a minimalist macOS reader inspired by high-quality print. Built with a focus on typography and a calm reading experience.")
                .font(.custom("Inter", size: 14))
                .lineSpacing(4)
                .foregroundColor(.followInk)

            VStack(alignment: .leading, spacing: 12) {
                LinkButton(title: "Privacy Policy", url: "https://followreader.app/privacy")
                LinkButton(title: "Terms of Service", url: "https://followreader.app/terms")
                LinkButton(title: "Support", url: "mailto:support@followreader.app")
            }
            .padding(.top, 12)
        }
    }
}

struct LinkButton: View {
    let title: String
    let url: String

    var body: some View {
        Button(action: {
            if let nsUrl = URL(string: url) {
                NSWorkspace.shared.open(nsUrl)
            }
        }) {
            Text(title)
                .foregroundColor(.followAccent)
                .font(.custom("Inter", size: 14).weight(.medium))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Settings Section
struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.custom("Inter", size: 11).weight(.bold))
                .foregroundColor(.followSecondaryText)
                .tracking(1)

            content
                .padding(20)
                .background(Color.followSurface)
                .cornerRadius(12)
        }
    }
}
