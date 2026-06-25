import SwiftUI
import CoreData

@main
struct FollowReaderApp: App {
    @StateObject private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(appState)
                .frame(minWidth: 1000, minHeight: 700)
                .onAppear {
                    appState.setupTheme()
                }
                .onChange(of: scenePhase) { phase in
                    switch phase {
                    case .active:
                        appState.handleAppBecameActive()
                    case .inactive:
                        appState.handleAppBecameInactive()
                    case .background:
                        appState.handleAppEnteredBackground()
                    @unknown default:
                        break
                    }
                }
        }
        .windowStyle(.titleBar)
        .commands {
            SidebarCommands()
            CommandGroup(replacing: .newItem) {
                Button("Import Book...") {
                    appState.showImportDialog = true
                }
                .keyboardShortcut("i", modifiers: .command)
            }
            CommandMenu("Reader") {
                Button("Toggle Full Screen") {
                    NSApp.keyWindow?.toggleFullScreen(nil)
                }
                .keyboardShortcut("f", modifiers: [.command, .control])

                Button("Toggle Sidebar") {
                    appState.toggleSidebar()
                }
                .keyboardShortcut("s", modifiers: [.command, .control])
            }
        }

        #if os(macOS)
        Settings {
            SettingsView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(appState)
        }
        #endif
    }
}

// MARK: - Content View (Root)
struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationView {
            LibraryView()
                .frame(minWidth: 600)

            // Detail view placeholder
            if let selectedBook = appState.selectedBook {
                ReaderView(book: selectedBook)
            } else {
                EmptyStateView(
                    title: "Select a Book",
                    message: "Choose a book from the library to start reading",
                    systemImage: "book.closed"
                )
            }
        }
        .navigationTitle("FollowReader")
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: { appState.toggleSidebar() }) {
                    Image(systemName: "sidebar.left")
                }
            }
        }
        .sheet(isPresented: $appState.showImportDialog) {
            ImportDialog()
        }
    }
}
