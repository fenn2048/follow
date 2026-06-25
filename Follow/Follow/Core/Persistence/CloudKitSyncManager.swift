import Foundation
import CloudKit
import CoreData
import Combine

// MARK: - CloudKit Sync Manager
@MainActor
class CloudKitSyncManager: ObservableObject {
    static let shared = CloudKitSyncManager()

    // MARK: - Published Properties
    @Published var syncStatus: SyncStatus = .idle
    @Published var lastSyncDate: Date?
    @Published var syncProgress: Double = 0.0
    @Published var errorMessage: String?

    // MARK: - Private Properties
    private let container: CKContainer
    private let database: CKDatabase
    private let userDefaults = UserDefaults.standard
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Sync Keys
    private enum SyncKeys {
        static let syncBooksEnabled = "syncBooksEnabled"
        static let syncProgressEnabled = "syncProgressEnabled"
        static let syncNotesEnabled = "syncNotesEnabled"
        static let syncSettingsEnabled = "syncSettingsEnabled"
        static let lastSyncDate = "lastSyncDate"
    }

    // MARK: - Initialization
    init() {
        self.container = CKContainer(identifier: "iCloud.com.followreader.app")
        self.database = container.privateCloudDatabase

        loadSyncSettings()
        checkAccountStatus()
    }

    // MARK: - Account Status
    func checkAccountStatus() {
        container.accountStatus { [weak self] status, error in
            DispatchQueue.main.async {
                switch status {
                case .available:
                    self?.syncStatus = .idle
                case .noAccount:
                    self?.syncStatus = .error("No iCloud account")
                case .restricted:
                    self?.syncStatus = .error("iCloud restricted")
                case .couldNotDetermine:
                    self?.syncStatus = .error("Cannot determine iCloud status")
                case .temporarilyUnavailable:
                    self?.syncStatus = .error("iCloud temporarily unavailable")
                @unknown default:
                    self?.syncStatus = .error("Unknown iCloud status")
                }

                if let error = error {
                    self?.errorMessage = error.localizedDescription
                }
            }
        }
    }

    // MARK: - Sync Settings
    var isSyncBooksEnabled: Bool {
        get { userDefaults.bool(forKey: SyncKeys.syncBooksEnabled) }
        set {
            userDefaults.set(newValue, forKey: SyncKeys.syncBooksEnabled)
            if newValue {
                startBookSync()
            }
        }
    }

    var isSyncProgressEnabled: Bool {
        get { userDefaults.bool(forKey: SyncKeys.syncProgressEnabled) }
        set { userDefaults.set(newValue, forKey: SyncKeys.syncProgressEnabled) }
    }

    var isSyncNotesEnabled: Bool {
        get { userDefaults.bool(forKey: SyncKeys.syncNotesEnabled) }
        set { userDefaults.set(newValue, forKey: SyncKeys.syncNotesEnabled) }
    }

    var isSyncSettingsEnabled: Bool {
        get { userDefaults.bool(forKey: SyncKeys.syncSettingsEnabled) }
        set { userDefaults.set(newValue, forKey: SyncKeys.syncSettingsEnabled) }
    }

    private func loadSyncSettings() {
        // Default values
        if !userDefaults.bool(forKey: "syncSettingsInitialized") {
            userDefaults.set(true, forKey: SyncKeys.syncProgressEnabled)
            userDefaults.set(true, forKey: SyncKeys.syncNotesEnabled)
            userDefaults.set(true, forKey: SyncKeys.syncSettingsEnabled)
            userDefaults.set(false, forKey: SyncKeys.syncBooksEnabled)
            userDefaults.set(true, forKey: "syncSettingsInitialized")
        }

        lastSyncDate = userDefaults.object(forKey: SyncKeys.lastSyncDate) as? Date
    }

    // MARK: - Sync Status
    func checkSyncStatus() {
        guard isSyncProgressEnabled || isSyncNotesEnabled || isSyncSettingsEnabled else {
            syncStatus = .idle
            return
        }

        syncStatus = .syncing

        // Check if we have pending changes
        let context = PersistenceController.shared.newBackgroundContext()
        context.perform {
            // Check for unsynced changes using persistent history
            let fetchRequest = NSPersistentHistoryChangeRequest.fetchHistory(after: self.lastSyncDate)

            do {
                let result = try context.execute(fetchRequest) as? NSPersistentHistoryResult
                if let transactions = result?.result as? [NSPersistentHistoryTransaction], !transactions.isEmpty {
                    self.syncStatus = .syncing
                    self.performSync()
                } else {
                    self.syncStatus = .completed
                }
            } catch {
                self.syncStatus = .error(error.localizedDescription)
            }
        }
    }

    // MARK: - Perform Sync
    func performSync() {
        guard syncStatus != .syncing else { return }

        syncStatus = .syncing
        syncProgress = 0.0

        Task {
            do {
                // Sync progress if enabled
                if isSyncProgressEnabled {
                    try await syncReadingProgress()
                    syncProgress = 0.33
                }

                // Sync notes if enabled
                if isSyncNotesEnabled {
                    try await syncNotes()
                    syncProgress = 0.66
                }

                // Sync settings if enabled
                if isSyncSettingsEnabled {
                    try await syncSettings()
                    syncProgress = 1.0
                }

                // Update last sync date
                lastSyncDate = Date()
                userDefaults.set(lastSyncDate, forKey: SyncKeys.lastSyncDate)

                syncStatus = .completed
            } catch {
                syncStatus = .error(error.localizedDescription)
                errorMessage = error.localizedDescription
            }
        }
    }

    // MARK: - Sync Reading Progress
    private func syncReadingProgress() async throws {
        let context = PersistenceController.shared.newBackgroundContext()

        try await context.perform {
            let fetchRequest: NSFetchRequest<ReadingProgress> = ReadingProgress.fetchRequest()
            let progresses = try context.fetch(fetchRequest)

            for progress in progresses {
                let snapshot = ProgressSnapshot(from: progress)
                let record = CKRecord(recordType: "ReadingProgress")
                record["id"] = snapshot.id.uuidString
                record["bookID"] = snapshot.bookID.uuidString
                record["chapterIndex"] = snapshot.chapterIndex
                record["pageNumber"] = snapshot.pageNumber
                record["characterOffset"] = snapshot.characterOffset
                record["percentage"] = snapshot.percentage
                record["updatedAt"] = snapshot.updatedAt

                try await self.database.save(record)
            }
        }
    }

    // MARK: - Sync Notes
    private func syncNotes() async throws {
        let context = PersistenceController.shared.newBackgroundContext()

        try await context.perform {
            let fetchRequest: NSFetchRequest<Note> = Note.fetchRequest()
            let notes = try context.fetch(fetchRequest)

            for note in notes {
                let snapshot = NoteSnapshot(from: note)
                let record = CKRecord(recordType: "Note")
                record["id"] = snapshot.id.uuidString
                record["bookID"] = snapshot.bookID.uuidString
                record["content"] = snapshot.content
                record["createdAt"] = snapshot.createdAt
                record["updatedAt"] = snapshot.updatedAt

                try await self.database.save(record)
            }
        }
    }

    // MARK: - Sync Settings
    private func syncSettings() async throws {
        let settings: [String: Any] = [
            "fontSize": UserDefaults.standard.double(forKey: "fontSize"),
            "fontFamily": UserDefaults.standard.string(forKey: "fontFamily") ?? "System",
            "lineSpacing": UserDefaults.standard.double(forKey: "lineSpacing"),
            "paragraphSpacing": UserDefaults.standard.double(forKey: "paragraphSpacing"),
            "isDarkMode": UserDefaults.standard.bool(forKey: "isDarkMode")
        ]

        let record = CKRecord(recordType: "Settings")
        record["settingsData"] = try JSONSerialization.data(withJSONObject: settings)
        record["updatedAt"] = Date()

        try await database.save(record)
    }

    // MARK: - Book File Sync
    func startBookSync() {
        guard isSyncBooksEnabled else { return }

        // Get iCloud Documents directory
        guard let iCloudURL = FileManager.default.url(forUbiquityContainerIdentifier: nil)?.appendingPathComponent("Documents") else {
            syncStatus = .error("Cannot access iCloud Documents")
            return
        }

        // Create directory if needed
        try? FileManager.default.createDirectory(at: iCloudURL, withIntermediateDirectories: true)

        // Copy books to iCloud
        let context = PersistenceController.shared.container.viewContext
        let fetchRequest: NSFetchRequest<Book> = Book.fetchRequest()

        do {
            let books = try context.fetch(fetchRequest)
            for book in books {
                let iCloudFileURL = iCloudURL.appendingPathComponent(book.fileURL.lastPathComponent)

                if !FileManager.default.fileExists(atPath: iCloudFileURL.path) {
                    // Check file size limit (100MB)
                    let fileSize = try FileManager.default.attributesOfItem(atPath: book.fileURL.path)[.size] as? Int64 ?? 0
                    if fileSize > 100 * 1024 * 1024 {
                        errorMessage = "Book '\(book.wrappedTitle)' exceeds 100MB limit"
                        continue
                    }

                    try FileManager.default.copyItem(at: book.fileURL, to: iCloudFileURL)
                }
            }
        } catch {
            syncStatus = .error(error.localizedDescription)
        }
    }

    // MARK: - Remote Change Handling
    func handleRemoteChange(_ notification: Notification) {
        // Handle remote changes from CloudKit
        guard isSyncProgressEnabled || isSyncNotesEnabled else { return }

        Task {
            await fetchRemoteChanges()
        }
    }

    private func fetchRemoteChanges() async {
        // Fetch remote changes and merge with local data
        // This would involve querying CloudKit for changes since last sync
        // and applying them to Core Data

        syncStatus = .syncing

        do {
            // Query for updated records
            let predicate = NSPredicate(value: true)
            let query = CKQuery(recordType: "ReadingProgress", predicate: predicate)

            let results = try await database.records(matching: query)
            // Process results and update local Core Data

            syncStatus = .completed
            lastSyncDate = Date()
            userDefaults.set(lastSyncDate, forKey: SyncKeys.lastSyncDate)
        } catch {
            syncStatus = .error(error.localizedDescription)
        }
    }

    // MARK: - Conflict Resolution
    func resolveConflict(local: Date, remote: Date) -> Bool {
        // Return true if remote should win (newer timestamp)
        return remote > local
    }

    // MARK: - Delete Sync Data
    func deleteSyncData() async throws {
        // Delete all CloudKit records
        let predicate = NSPredicate(value: true)

        // Delete ReadingProgress records
        let progressQuery = CKQuery(recordType: "ReadingProgress", predicate: predicate)
        let progressResults = try await database.records(matching: progressQuery)
        for (recordID, _) in progressResults.matchResults {
            try await database.deleteRecord(withID: recordID)
        }

        // Delete Note records
        let noteQuery = CKQuery(recordType: "Note", predicate: predicate)
        let noteResults = try await database.records(matching: noteQuery)
        for (recordID, _) in noteResults.matchResults {
            try await database.deleteRecord(withID: recordID)
        }

        // Delete Settings records
        let settingsQuery = CKQuery(recordType: "Settings", predicate: predicate)
        let settingsResults = try await database.records(matching: settingsQuery)
        for (recordID, _) in settingsResults.matchResults {
            try await database.deleteRecord(withID: recordID)
        }

        // Reset local sync state
        lastSyncDate = nil
        userDefaults.removeObject(forKey: SyncKeys.lastSyncDate)
    }

    // MARK: - Calculate Sync Size
    func calculateSyncSize() -> String {
        let context = PersistenceController.shared.container.viewContext

        var totalSize: Int64 = 0

        // Calculate progress data size
        let progressRequest: NSFetchRequest<ReadingProgress> = ReadingProgress.fetchRequest()
        if let progresses = try? context.fetch(progressRequest) {
            totalSize += Int64(progresses.count * 200) // Approximate size per progress
        }

        // Calculate notes size
        let notesRequest: NSFetchRequest<Note> = Note.fetchRequest()
        if let notes = try? context.fetch(notesRequest) {
            totalSize += notes.reduce(0) { $0 + Int64($1.content.count * 2) } // UTF-16
        }

        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: totalSize)
    }
}
